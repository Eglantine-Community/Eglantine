// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#pragma once

#include <algorithm>
#include <array>
#include <cstddef>
#include <cstring>
#include <span>
#include <vector>

#include "common/common_types.h"
#include "common/elf.h"

namespace Core {

struct ScarletNxFdeRange {
    u64 start{};
    u64 size{};
};

struct ScarletNxModuleMetadata {
    std::vector<u64> functions;
    std::vector<u64> relptrs;
    std::vector<ScarletNxFdeRange> fdes;
    bool has_mod0{};
};

namespace scarletnx_metadata_detail {

constexpr u32 ScarletNxMod0Magic = 0x30444F4D;
constexpr u64 ScarletNxMod0Size = 0x18;
constexpr u64 ScarletNxElfDtGnuHash = 0x6ffffef5;

struct Elf64Rel {
    Common::ELF::Elf64_Addr r_offset;
    Common::ELF::Elf64_Xword r_info;
};

constexpr bool InsideImage(u64 offset, u64 length, u64 total) {
    return offset <= total && length <= total - offset;
}

template <typename T>
bool ReadImageAt(std::span<const u8> image, u64 offset, T& out) {
    if (!InsideImage(offset, sizeof(T), image.size())) {
        return false;
    }
    std::memcpy(&out, image.data() + offset, sizeof(T));
    return true;
}

inline bool ReadMod0Field(std::span<const u8> image, u64 mod0_off, u64 field_off, u64& out) {
    u32 raw{};
    if (!ReadImageAt(image, mod0_off + field_off, raw)) {
        return false;
    }
    if ((raw & 0x80000000u) == 0) {
        out = mod0_off + raw;
        return true;
    }
    const u64 magnitude = (u64{1} << 32) - raw;
    if (magnitude > mod0_off) {
        return false;
    }
    out = mod0_off - magnitude;
    return true;
}

inline bool DecodeLeb128(std::span<const u8> image, u64 end, u64& at, bool is_signed, u64& out) {
    u64 value = 0;
    unsigned shift = 0;
    u8 byte = 0;
    do {
        if (at >= end || shift >= 64) {
            return false;
        }
        byte = image[at++];
        value |= u64{static_cast<u8>(byte & 0x7fu)} << shift;
        shift += 7;
    } while ((byte & 0x80u) != 0);
    if (is_signed && shift < 64 && (byte & 0x40u) != 0) {
        value |= ~u64{0} << shift;
    }
    out = value;
    return true;
}

inline bool DecodeDwEhPe(std::span<const u8> image, u64 end, u64& at, u8 encoding, u64 base,
                         u64& out) {
    const u64 field = at;
    u64 value = 0;
    u64 size = 0;
    if (encoding == 0xffu || (encoding & 0x80u) != 0) {
        return false;
    }
    switch (encoding & 0x0fu) {
    case 0x00u:
    case 0x04u:
    case 0x0cu:
        size = 8;
        break;
    case 0x01u:
        if (!DecodeLeb128(image, end, at, false, value)) {
            return false;
        }
        break;
    case 0x02u:
    case 0x0au:
        size = 2;
        break;
    case 0x03u:
    case 0x0bu:
        size = 4;
        break;
    case 0x09u:
        if (!DecodeLeb128(image, end, at, true, value)) {
            return false;
        }
        break;
    default:
        return false;
    }
    if (size != 0) {
        if (!InsideImage(at, size, end)) {
            return false;
        }
        if (size == 2) {
            u16 v{};
            std::memcpy(&v, image.data() + at, sizeof(v));
            value = (encoding & 0x08u) != 0 ? static_cast<u64>(static_cast<s64>(static_cast<s16>(v)))
                                            : u64{v};
        } else if (size == 4) {
            u32 v{};
            std::memcpy(&v, image.data() + at, sizeof(v));
            value = (encoding & 0x08u) != 0 ? static_cast<u64>(static_cast<s64>(static_cast<s32>(v)))
                                            : u64{v};
        } else {
            std::memcpy(&value, image.data() + at, sizeof(value));
        }
        at += size;
    }
    switch (encoding & 0x70u) {
    case 0x00u:
        break;
    case 0x10u:
        value += field;
        break;
    case 0x30u:
        value += base;
        break;
    default:
        return false;
    }
    out = value;
    return true;
}

inline bool ReadCieFdeEncoding(std::span<const u8> image, u64 cie, u8& fde_encoding) {
    fde_encoding = 0;
    if (!InsideImage(cie, 9, image.size())) {
        return false;
    }
    u32 length{};
    u32 cie_id{};
    if (!ReadImageAt(image, cie, length) || !ReadImageAt(image, cie + 4, cie_id)) {
        return false;
    }
    if (length < 6 || length == 0xffffffffu || cie_id != 0) {
        return false;
    }
    if (!InsideImage(cie, u64{4} + length, image.size())) {
        return false;
    }
    const u64 end = cie + 4 + length;
    const u8 version = image[cie + 8];
    if (version != 1 && version != 3) {
        return false;
    }
    const u64 aug_start = cie + 9;
    const void* nul = std::memchr(image.data() + aug_start, 0, static_cast<std::size_t>(end - aug_start));
    if (!nul) {
        return false;
    }
    const std::size_t aug_len =
        static_cast<std::size_t>(static_cast<const u8*>(nul) - (image.data() + aug_start));
    u64 at = aug_start + aug_len + 1;
    u64 ignored{};
    if (!DecodeLeb128(image, end, at, false, ignored) || !DecodeLeb128(image, end, at, true, ignored)) {
        return false;
    }
    if (version == 1) {
        if (at >= end) {
            return false;
        }
        ++at;
    } else if (!DecodeLeb128(image, end, at, false, ignored)) {
        return false;
    }
    if (aug_len == 0) {
        return true;
    }
    if (image[aug_start] != 'z') {
        return false;
    }
    if (!DecodeLeb128(image, end, at, false, ignored)) {
        return false;
    }
    for (std::size_t i = 1; i < aug_len; ++i) {
        switch (static_cast<char>(image[aug_start + i])) {
        case 'R':
            if (at >= end) {
                return false;
            }
            fde_encoding = image[at++];
            break;
        case 'P': {
            if (at >= end) {
                return false;
            }
            const u8 enc = image[at++];
            if (!DecodeDwEhPe(image, end, at, static_cast<u8>(enc & 0x7fu), 0, ignored)) {
                return false;
            }
            break;
        }
        case 'L':
            if (at >= end) {
                return false;
            }
            ++at;
            break;
        case 'S':
        case 'B':
            break;
        default:
            return false;
        }
    }
    return true;
}

}

inline ScarletNxModuleMetadata ExtractScarletNxModuleMetadata(std::span<const u8> image, u64 text_off,
                                                              std::size_t text_size) {
    namespace Elf = Common::ELF;
    ScarletNxModuleMetadata result;
    if (image.size() < 8 || text_size == 0 ||
        !scarletnx_metadata_detail::InsideImage(text_off, text_size, image.size())) {
        return result;
    }

    const auto is_code_offset = [&](u64 offset) {
        return (offset & 3) == 0 && offset >= text_off && offset - text_off < text_size;
    };

    u32 mod0_off{};
    if (!scarletnx_metadata_detail::ReadImageAt(image, 4, mod0_off) ||
        !scarletnx_metadata_detail::InsideImage(mod0_off, scarletnx_metadata_detail::ScarletNxMod0Size,
                                                image.size())) {
        return result;
    }
    u32 magic{};
    if (!scarletnx_metadata_detail::ReadImageAt(image, mod0_off, magic) ||
        magic != scarletnx_metadata_detail::ScarletNxMod0Magic) {
        return result;
    }

    u64 dynamic_off{};
    u64 ehf_start{};
    u64 ehf_end{};
    if (!scarletnx_metadata_detail::ReadMod0Field(image, mod0_off, 4, dynamic_off) ||
        !scarletnx_metadata_detail::ReadMod0Field(image, mod0_off, 16, ehf_start) ||
        !scarletnx_metadata_detail::ReadMod0Field(image, mod0_off, 20, ehf_end)) {
        return result;
    }
    result.has_mod0 = true;

    constexpr std::size_t DtCount = 38;
    std::array<u64, DtCount> dt_val{};
    std::array<bool, DtCount> dt_have{};
    u64 gnu_hash{};
    bool have_gnu_hash = false;

    if (dynamic_off < image.size()) {
        for (u64 at = dynamic_off;
             scarletnx_metadata_detail::InsideImage(at, sizeof(Elf::Elf64_Dyn), image.size());
             at += sizeof(Elf::Elf64_Dyn)) {
            Elf::Elf64_Dyn dyn{};
            std::memcpy(&dyn, image.data() + at, sizeof(dyn));
            if (dyn.d_tag == Elf::ElfDtNull) {
                break;
            }
            const u64 tag = static_cast<u64>(dyn.d_tag);
            if (tag < DtCount && !dt_have[tag]) {
                dt_have[tag] = true;
                dt_val[tag] = dyn.d_un.d_val;
            } else if (tag == scarletnx_metadata_detail::ScarletNxElfDtGnuHash && !have_gnu_hash) {
                have_gnu_hash = true;
                gnu_hash = dyn.d_un.d_val;
            }
        }
    }

    const bool valid_elf64 =
        !dt_have[Elf::ElfDtSyment] || dt_val[Elf::ElfDtSyment] == sizeof(Elf::Elf64_Sym);
    if (valid_elf64 && dt_have[Elf::ElfDtSymtab]) {
        u64 sym_count = 0;
        bool have_count = false;
        if (dt_have[Elf::ElfDtHash] &&
            scarletnx_metadata_detail::InsideImage(dt_val[Elf::ElfDtHash], 8, image.size())) {
            u32 nchain{};
            scarletnx_metadata_detail::ReadImageAt(image, dt_val[Elf::ElfDtHash] + 4, nchain);
            sym_count = nchain;
            have_count = true;
        } else if (have_gnu_hash &&
                   scarletnx_metadata_detail::InsideImage(gnu_hash, 16, image.size())) {
            u32 nbuckets{};
            u32 symoffset{};
            u32 bloom_size{};
            scarletnx_metadata_detail::ReadImageAt(image, gnu_hash, nbuckets);
            scarletnx_metadata_detail::ReadImageAt(image, gnu_hash + 4, symoffset);
            scarletnx_metadata_detail::ReadImageAt(image, gnu_hash + 8, bloom_size);
            const u64 bloom_bytes = u64{16} + u64{bloom_size} * 8;
            if (scarletnx_metadata_detail::InsideImage(gnu_hash, bloom_bytes, image.size()) &&
                scarletnx_metadata_detail::InsideImage(gnu_hash + bloom_bytes, u64{nbuckets} * 4,
                                                       image.size())) {
                const u64 buckets_off = gnu_hash + bloom_bytes;
                u32 last = 0;
                for (u32 i = 0; i < nbuckets; ++i) {
                    u32 bucket{};
                    scarletnx_metadata_detail::ReadImageAt(image, buckets_off + u64{i} * 4, bucket);
                    if (bucket > last) {
                        last = bucket;
                    }
                }
                if (last == 0) {
                    sym_count = symoffset;
                    have_count = true;
                } else if (last >= symoffset) {
                    const u64 chains_off = buckets_off + u64{nbuckets} * 4;
                    u64 idx = last;
                    for (;; ++idx) {
                        const u64 link = chains_off + (idx - symoffset) * 4;
                        if (!scarletnx_metadata_detail::InsideImage(link, 4, image.size())) {
                            break;
                        }
                        u32 chain_val{};
                        scarletnx_metadata_detail::ReadImageAt(image, link, chain_val);
                        if ((chain_val & 1u) != 0) {
                            sym_count = idx + 1;
                            have_count = true;
                            break;
                        }
                    }
                }
            }
        } else if (dt_have[Elf::ElfDtStrtab] && dt_val[Elf::ElfDtStrtab] > dt_val[Elf::ElfDtSymtab]) {
            sym_count =
                (dt_val[Elf::ElfDtStrtab] - dt_val[Elf::ElfDtSymtab]) / sizeof(Elf::Elf64_Sym);
            have_count = true;
        }

        if (have_count && dt_val[Elf::ElfDtSymtab] <= image.size()) {
            const u64 max_syms =
                (image.size() - dt_val[Elf::ElfDtSymtab]) / sizeof(Elf::Elf64_Sym);
            const u64 count = std::min(sym_count, max_syms);
            for (u64 i = 0; i < count; ++i) {
                Elf::Elf64_Sym sym{};
                std::memcpy(&sym,
                            image.data() + dt_val[Elf::ElfDtSymtab] + i * sizeof(Elf::Elf64_Sym),
                            sizeof(sym));
                if (sym.st_shndx != Elf::ElfShnUndef &&
                    Elf::ElfStType(sym.st_info) == Elf::ElfTypeFunc &&
                    is_code_offset(sym.st_value)) {
                    result.functions.push_back(sym.st_value);
                }
            }
        }
    }

    if (valid_elf64) {
        if (dt_have[Elf::ElfDtInit] && is_code_offset(dt_val[Elf::ElfDtInit])) {
            result.functions.push_back(dt_val[Elf::ElfDtInit]);
        }
        if (dt_have[Elf::ElfDtFini] && is_code_offset(dt_val[Elf::ElfDtFini])) {
            result.functions.push_back(dt_val[Elf::ElfDtFini]);
        }
        const auto scan_fn_array = [&](u32 addr_tag, u32 size_tag) {
            if (!dt_have[addr_tag] || !dt_have[size_tag]) {
                return;
            }
            const u64 arr = dt_val[addr_tag];
            const u64 sz = dt_val[size_tag];
            if ((sz % sizeof(u64)) != 0 ||
                !scarletnx_metadata_detail::InsideImage(arr, sz, image.size())) {
                return;
            }
            for (u64 off = 0; off < sz; off += sizeof(u64)) {
                u64 fn{};
                std::memcpy(&fn, image.data() + arr + off, sizeof(fn));
                if (is_code_offset(fn)) {
                    result.functions.push_back(fn);
                }
            }
        };
        scan_fn_array(Elf::ElfDtInitArray, Elf::ElfDtInitArraySz);
        scan_fn_array(Elf::ElfDtFiniArray, Elf::ElfDtFiniArraySz);

        const auto record_relptr_at = [&](u64 target) {
            u64 value{};
            if (scarletnx_metadata_detail::ReadImageAt(image, target, value) &&
                is_code_offset(value)) {
                result.relptrs.push_back(value);
            }
        };

        if (dt_have[Elf::ElfDtRela] && dt_have[Elf::ElfDtRelasz]) {
            const u64 ent =
                dt_have[Elf::ElfDtRelaent] ? dt_val[Elf::ElfDtRelaent] : sizeof(Elf::Elf64_Rela);
            const u64 sz = dt_val[Elf::ElfDtRelasz];
            if (ent == sizeof(Elf::Elf64_Rela) && (sz % ent) == 0 &&
                scarletnx_metadata_detail::InsideImage(dt_val[Elf::ElfDtRela], sz, image.size())) {
                for (u64 at = dt_val[Elf::ElfDtRela]; at < dt_val[Elf::ElfDtRela] + sz; at += ent) {
                    Elf::Elf64_Rela rela{};
                    std::memcpy(&rela, image.data() + at, sizeof(rela));
                    if (Elf::Elf64RelType(rela.r_info) == Elf::ElfAArch64Relative) {
                        const u64 target = static_cast<u64>(rela.r_addend);
                        if (is_code_offset(target)) {
                            result.relptrs.push_back(target);
                        }
                    }
                }
            }
        }

        if (dt_have[Elf::ElfDtRel] && dt_have[Elf::ElfDtRelsz]) {
            const u64 ent = dt_have[Elf::ElfDtRelent] ? dt_val[Elf::ElfDtRelent]
                                                      : sizeof(scarletnx_metadata_detail::Elf64Rel);
            const u64 sz = dt_val[Elf::ElfDtRelsz];
            if (ent == sizeof(scarletnx_metadata_detail::Elf64Rel) && (sz % ent) == 0 &&
                scarletnx_metadata_detail::InsideImage(dt_val[Elf::ElfDtRel], sz, image.size())) {
                for (u64 at = dt_val[Elf::ElfDtRel]; at < dt_val[Elf::ElfDtRel] + sz; at += ent) {
                    scarletnx_metadata_detail::Elf64Rel rel{};
                    std::memcpy(&rel, image.data() + at, sizeof(rel));
                    if (Elf::Elf64RelType(rel.r_info) == Elf::ElfAArch64Relative) {
                        record_relptr_at(rel.r_offset);
                    }
                }
            }
        }

        if (dt_have[Elf::ElfDtJmpRel] && dt_have[Elf::ElfDtPltRelSz]) {
            const bool is_rel =
                dt_have[Elf::ElfDtPltRel] && dt_val[Elf::ElfDtPltRel] == Elf::ElfDtRel;
            const u64 ent =
                is_rel ? sizeof(scarletnx_metadata_detail::Elf64Rel) : sizeof(Elf::Elf64_Rela);
            const u64 sz = dt_val[Elf::ElfDtPltRelSz];
            if ((sz % ent) == 0 &&
                scarletnx_metadata_detail::InsideImage(dt_val[Elf::ElfDtJmpRel], sz, image.size())) {
                for (u64 at = dt_val[Elf::ElfDtJmpRel]; at < dt_val[Elf::ElfDtJmpRel] + sz;
                     at += ent) {
                    scarletnx_metadata_detail::Elf64Rel rel{};
                    std::memcpy(&rel, image.data() + at, sizeof(rel));
                    if (Elf::Elf64RelType(rel.r_info) == Elf::ElfAArch64JumpSlot) {
                        record_relptr_at(rel.r_offset);
                    }
                }
            }
        }

        if (dt_have[Elf::ElfDtRelr] && dt_have[Elf::ElfDtRelrsz]) {
            const u64 ent = dt_have[Elf::ElfDtRelrent] ? dt_val[Elf::ElfDtRelrent] : sizeof(u64);
            const u64 sz = dt_val[Elf::ElfDtRelrsz];
            if (ent == sizeof(u64) && (sz % sizeof(u64)) == 0 &&
                scarletnx_metadata_detail::InsideImage(dt_val[Elf::ElfDtRelr], sz, image.size())) {
                u64 where = 0;
                for (u64 at = dt_val[Elf::ElfDtRelr]; at < dt_val[Elf::ElfDtRelr] + sz;
                     at += sizeof(u64)) {
                    u64 entry{};
                    std::memcpy(&entry, image.data() + at, sizeof(entry));
                    if ((entry & 1u) == 0) {
                        record_relptr_at(entry);
                        where = entry + sizeof(u64);
                        continue;
                    }
                    u64 bits = entry >> 1;
                    for (unsigned bit = 0; bit < 63 && bits != 0; ++bit, bits >>= 1) {
                        if ((bits & 1u) != 0) {
                            record_relptr_at(where + u64{bit} * sizeof(u64));
                        }
                    }
                    where += u64{63} * sizeof(u64);
                }
            }
        }
    }

    if (ehf_start < ehf_end && ehf_end <= image.size() && ehf_end - ehf_start >= 4 &&
        image[ehf_start] == 1 && image[ehf_start + 3] == 0x3bu) {
        u64 at = ehf_start + 4;
        u64 eh_frame_ptr{};
        u64 fde_count{};
        if (scarletnx_metadata_detail::DecodeDwEhPe(image, ehf_end, at, image[ehf_start + 1],
                                                    ehf_start, eh_frame_ptr) &&
            scarletnx_metadata_detail::DecodeDwEhPe(image, ehf_end, at, image[ehf_start + 2],
                                                    ehf_start, fde_count)) {
            bool have_cached_cie = false;
            u64 cached_cie_off = 0;
            u8 cached_cie_enc = 0;
            for (u64 i = 0; i < fde_count; ++i) {
                if (!scarletnx_metadata_detail::InsideImage(at + i * 8, 8, ehf_end)) {
                    break;
                }
                s32 fde_rel{};
                scarletnx_metadata_detail::ReadImageAt(image, at + i * 8 + 4, fde_rel);
                const u64 fde_off = ehf_start + static_cast<u64>(static_cast<s64>(fde_rel));
                u32 fde_len{};
                u32 cie_ptr{};
                if (!scarletnx_metadata_detail::InsideImage(fde_off, 8, image.size()) ||
                    !scarletnx_metadata_detail::ReadImageAt(image, fde_off, fde_len) ||
                    !scarletnx_metadata_detail::ReadImageAt(image, fde_off + 4, cie_ptr)) {
                    break;
                }
                if (fde_len == 0 || fde_len == 0xffffffffu || cie_ptr == 0 || cie_ptr > fde_off + 4 ||
                    !scarletnx_metadata_detail::InsideImage(fde_off, u64{4} + fde_len,
                                                            image.size())) {
                    break;
                }
                const u64 cie_off = fde_off + 4 - cie_ptr;
                u8 fde_enc = 0;
                if (have_cached_cie && cached_cie_off == cie_off) {
                    fde_enc = cached_cie_enc;
                } else {
                    if (!scarletnx_metadata_detail::ReadCieFdeEncoding(image, cie_off, fde_enc)) {
                        break;
                    }
                    have_cached_cie = true;
                    cached_cie_off = cie_off;
                    cached_cie_enc = fde_enc;
                }
                const u64 fde_end = fde_off + 4 + fde_len;
                u64 fde_at = fde_off + 8;
                u64 fn_start{};
                u64 fn_len{};
                if (!scarletnx_metadata_detail::DecodeDwEhPe(image, fde_end, fde_at, fde_enc, 0,
                                                             fn_start) ||
                    !scarletnx_metadata_detail::DecodeDwEhPe(
                        image, fde_end, fde_at, static_cast<u8>(fde_enc & 0x0fu), 0, fn_len)) {
                    break;
                }
                const bool valid_len =
                    fn_len > 0 && ((fde_enc & 0x08u) == 0 || static_cast<s64>(fn_len) > 0);
                if (is_code_offset(fn_start) && valid_len) {
                    const u64 clamped = std::min(fn_len, text_off + text_size - fn_start);
                    result.fdes.push_back({fn_start, clamped});
                    result.functions.push_back(fn_start);
                }
            }
        }
    }

    std::sort(result.functions.begin(), result.functions.end());
    result.functions.erase(std::unique(result.functions.begin(), result.functions.end()),
                           result.functions.end());
    std::sort(result.relptrs.begin(), result.relptrs.end());
    result.relptrs.erase(std::unique(result.relptrs.begin(), result.relptrs.end()),
                         result.relptrs.end());
    std::sort(result.fdes.begin(), result.fdes.end(),
              [](const ScarletNxFdeRange& a, const ScarletNxFdeRange& b) {
                  return a.start != b.start ? a.start < b.start : a.size > b.size;
              });
    result.fdes.erase(
        std::unique(result.fdes.begin(), result.fdes.end(),
                    [](const ScarletNxFdeRange& a, const ScarletNxFdeRange& b) {
                        return a.start == b.start && a.size == b.size;
                    }),
        result.fdes.end());
    return result;
}

}
