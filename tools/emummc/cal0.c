/* SPDX-License-Identifier: GPL-3.0-or-later */
/* cal0.c - a synthetic PRODINFO and PRODINFOF for tools/emummc: the calibration of a console of its own, as the zero
   secure boot key makes its keys its own. Nothing in it is a console's: no serial number, certificate, key or MAC
   address of one, no signature.

   The calibration binary ([SWITCHBREW] "Calibration", CalibrationBinary; [AMS] amsmitm_prodinfo_utils.cpp):
   - a header of 40h bytes: "CAL0" at 0, the version (4h), the body's size (8h), the model (Ch, u16), the update
     count (Eh, u16), the CRC-16 of bytes 0-1Dh at 1Eh, the SHA-256 of the body at 20h; the body from 40h.
   - the body's fields at their offsets; each is a block from its offset to the next field's, its last two bytes the
     CRC-16 of the bytes before them (the data, then zeros): the blocks Atmosphère checks have exactly these sizes
     (the serial number 20h at 250h, the ECC B-233 certificate 190h at 480h, the SSL key 120h at 9B0h, the SSL
     certificate size 10h at AD0h, the amiibo root certificates 80h at 35A0h and A0h at 36A0h, the extended SSL key
     140h at 3AE0h, the RSA-2048 device key and certificate 250h at 3D70h and 3FC0h), and so do the battery lot
     (20h at 2CE0h) and version (10h at 4310h) that libstratosphere's cal reads ([AMS] cal_battery_api.cpp).
   - three blocks end in a SHA-256 instead: the SSL certificate (800h at AE0h, the hash at 12E0h over its first
     SslCertificateSize bytes), the random number (1000h at 1300h, its hash at 2300h) and the game card certificate
     (400h at 2440h, its hash at 2840h).
   The CRC-16 ([AMS] cal_crc_utils.cpp, [SWITCHBREW]) is given there as a table of 16 entries over nibbles, low nibble
   first; that table is the reflected polynomial A001h, so here it is that polynomial bit by bit.

   The values (*unverified*: not seen read by a system module here; the others are the ones the boot needs):
   - the header: version 7 *unverified* (Atmosphère's blank calibration keeps the console's), the body 7FC0h bytes
     (all of the 8000h, as Atmosphère's blank calibration has it, which settings reads when Exosphère blanks
     PRODINFO), model 0 *unverified*, update count 1 *unverified*.
   - ConfigurationId1 (40h) "MP_00_01_00_00" *unverified*.
   - the WLAN country codes (80h: count, last index, 3-byte codes): one, "US" *unverified*.
   - WlanMacAddress (210h) 02:00:00:00:00:01 and BdAddress (220h) 02:00:00:00:00:02: locally administered, no
     vendor's. Each is a block of 8 bytes, as the accelerometer's and gyroscope's 6-byte fields after them: its CRC-16
     right after the address (216h, 226h), the rest of the 10h to the next field unused (zeros). Seen on xspe's
     console 2026-12-09 (23.0.0): settings answers set:cal GetWirelessLanMacAddress and GetBluetoothBdAddress with
     2105-0582 (CalibrationDataCrcError) when the CRC is only at 21Eh/22Eh (a block of 10h, as
     [SWITCHBREW]'s "padded to 16 bytes" reads), and with the address when it is at 216h/226h.
   - the accelerometer's offset (230h) and the gyroscope's (240h) zeros; their scales (238h, 248h) 4000h and 343Bh on
     each axis *unverified*.
   - SerialNumber (250h) "XAW00000000000": Atmosphère's own blank serial number (14 characters, letters and digits
     as it checks); its PRODINFO backup on the SD card is then named BLANK_PRODINFO_....
   - the eTicket device key and certificate (with a keys file's eticket_rsa_kek; else zeros with their CRCs):
     es reads the key (set:cal GetEticketDeviceKey: ExtendedRsa2048ETicketKey, 3890h, 240h bytes, as the calibration
     version is below 9 [SWITCHBREW] "Settings services") and has spl load it (spl:es LoadEsDeviceKey, 11h), and
     Exosphère takes it apart ([AMS] secmon_smc_aes.cpp DecryptDeviceUniqueDataImpl, ImportEsDeviceKey;
     secmon_smc_device_unique_data.cpp DecryptDeviceUniqueData): a 16-byte IV, then AES-128-CTR (the IV as the
     big-endian counter) over 220h bytes - the private exponent d (100h, big-endian), the modulus n (100h), the
     public exponent (4 bytes, big-endian 65537) and zeros to 210h, then 8 zero bytes and the device id (8 bytes,
     big-endian: its low 56 bits must be the fuses' device id) - then the GMAC of those 220h plain bytes (AES-GCM
     with the same key and the 16-byte IV, the bytes as its additional data, its 16-byte tag). The key is the
     data key Exosphère unseals from es's access key and key source: D(D(D(master key 0, the static source),
     eticket_rsa_kekek_source), eticket_rsa_kek_source), which is the keys file's eticket_rsa_kek (checked
     2026-12-08 against a console's keys file, the static source Exosphère's KeyType Default XOR the
     ImportEsDeviceKey seal mask, so it is not unique to a console). The key pair is made by rsa2048_make from
     the seed CAL0_ES_SEED, so every image holds the same one; the IV is the first 16 bytes of SHA-256 of the seed.
     The device id is 0: xspe's fuses give 0 (FUSE_OPT_FAB_CODE, LOT_CODE_0, WAFER_ID, X/Y_COORDINATE read 0;
     [AMS] fuse_api.cpp GetDeviceId).
     Rsa2048ETicketCertificate (2A90h, 240h) holds its public part in the certificate format of [3DBREW]
     "Certificates": the signature type 10005h (ECDSA with SHA-256, big-endian: an RSA-2048 key in 240h bytes leaves
     room only for an ECDSA signature), the signature (3Ch) and its padding (40h) zeros - no signature is made, es
     verifying it at boot is *unverified* -, the issuer "Root-XSPE" (80h) *unverified*, the key type 1, RSA-2048
     (C0h), the name "NX" and the device id in 16 hex digits then "-0" (C4h; the id's digits at C6h as Atmosphère
     reads a device certificate's) *unverified*, the expiry 0, the modulus (108h) and the exponent (208h).
     The old 220h-byte key (2860h) stays zeros: GetEticketDeviceKey falls back to it only when the extended one is
     not programmed.
   - the ECC and RSA device keys and certificates, the SSL key, the game card key, the amiibo keys and certificates,
     the other extended keys: zeros with their CRCs (no key or signature is made; a service that checks a
     certificate's signature refuses them). The device certificates hold no device id, so Atmosphère makes no secure
     backup of this calibration (IsValidForSecureBackup).
   - SslCertificateSize (AD0h) 800h with 800h zero bytes: Atmosphère's check hashes the whole 800h when the size is
     0, a size of 800h makes its hash and the size-bound one the same; the random number and the game card
     certificate zeros; the three hashes those bytes'.
   - BatteryLot (2CE0h) "XSPE00000000" *unverified*; BatteryVersion (4310h) 0, HAC-003, the Icosa's battery.
   - SpeakerCalibrationValue (2D00h) zeros *unverified*.
   - RegionCode (3510h) 1, the USA (settings' GetRegionCode; [AMS] settings_region.hpp: 0 Japan, 1 USA, 2 Europe, 3
     Australia, 4 HK/TW/KR, 5 China).
   - ProductModel (3740h) 1, Nx (the Icosa the fuses describe); ColorVariation (3750h) 0, Default.
   - LcdBacklightBrightnessMapping (3760h) zeros *unverified*.
   - LcdVendorId (3D60h) 10h 00h 09h: JDI, model 0, board 9 (Icosa, JDI), the panel src/dev/soc/tegra/dsi.lisp answers.
   - UsbTypeCPowerSourceCircuitVersion (4210h) 0 *unverified*.
   - the housing colors (R, G, B, A) *unverified*: sub (4220h) and bezel (4230h) 0Fh 0Fh 0Fh FFh, black; main 1 to
     3 (4240h-4260h) 82h 82h 82h FFh, gray.
   - the analog sticks' module types, parameters and calibration (4270h-42E0h): zeros (the Icosa has none).
   - ConsoleSixAxisSensorModuleType (42F0h) 1, LSM6DS3H *unverified*; its horizontal offset (4300h) zeros.
   - TouchIcVendorId (4320h) 0, ColorModel (4330h) 0, ConsoleSixAxisSensorMountType (4340h) 0 *unverified*.
   The bytes from 4350h to the body's end are zeros.

   The calibration file (PRODINFOF, [SWITCHBREW] "CalibrationFile": a FAT12): an empty FAT12 over the partition,
   512-byte sectors, clusters of 2 KiB, two FATs, 512 root entries, the label CALIBRATION *unverified* (no system
   module is known to read it at boot). */
#include "cal0.h"

#include "crypt.h"

#include <stdio.h>
#include <string.h>

uint16_t cal0_crc16(const void *data, uint32_t n)
{
    const uint8_t *p = data;
    uint16_t crc = 0x55AA;
    while (n--) {
        crc ^= *p++;
        for (int b = 0; b < 8; b++)
            crc = (uint16_t)((crc & 1) ? (crc >> 1) ^ 0xA001 : crc >> 1);
    }
    return crc;
}

static void w16(uint8_t *p, uint32_t v) { p[0] = (uint8_t)v; p[1] = (uint8_t)(v >> 8); }
static void w32(uint8_t *p, uint32_t v) { w16(p, v & 0xFFFF); w16(p + 2, v >> 16); }

/* the body's CRC-16 blocks: each from its offset to the next one's ([SWITCHBREW]'s fields), the last to 4350h */
static const uint16_t crc_blocks[] = {
    0x0040, 0x0080, 0x0210, 0x0220, 0x0230, 0x0238, 0x0240, 0x0248, 0x0250, 0x0270, 0x02B0, 0x0440, 0x0480,
    0x0610, 0x0650, 0x07E0, 0x0820, 0x09B0, 0x0AD0, 0x2320, 0x2860, 0x2A90, 0x2CE0, 0x2D00, 0x3510, 0x3520,
    0x3580, 0x35A0, 0x3620, 0x3670, 0x36A0, 0x3740, 0x3750, 0x3760, 0x3770, 0x37D0, 0x3830, 0x3890, 0x3AE0,
    0x3C20, 0x3D60, 0x3D70, 0x3FC0, 0x4210, 0x4220, 0x4230, 0x4240, 0x4250, 0x4260, 0x4270, 0x4280, 0x42A0,
    0x42B0, 0x42C0, 0x42E0, 0x42F0, 0x4300, 0x4310, 0x4320, 0x4330, 0x4340, 0x4350};
/* where a block's end is not the next CRC block's start: the SHA-256 blocks between */
static uint16_t block_end(int i)
{
    switch (crc_blocks[i]) {
    case 0x0040: return 0x0060; /* ConfigurationId1; 60h-7Fh reserved */
    case 0x0210: return 0x0218; /* WlanMacAddress: 8 bytes (settings), 218h-21Fh unused */
    case 0x0220: return 0x0228; /* BdAddress: the same, 228h-22Fh unused */
    case 0x0AD0: return 0x0AE0; /* then the SSL certificate, the random number (SHA-256) */
    case 0x2320: return 0x2440; /* then the game card certificate (SHA-256) */
    default: return crc_blocks[i + 1];
    }
}

static const struct {
    uint16_t data, size, hash; /* the hashed bytes, their count, the SHA-256 after them */
} sha_blocks[] = {{0x0AE0, 0x800, 0x12E0}, {0x1300, 0x1000, 0x2300}, {0x2440, 0x400, 0x2840}};

static void rgba(uint8_t *p, uint8_t r, uint8_t g, uint8_t b)
{
    p[0] = r;
    p[1] = g;
    p[2] = b;
    p[3] = 0xFF;
}

static void be32(uint8_t *p, uint32_t v)
{
    for (int i = 0; i < 4; i++)
        p[i] = (uint8_t)(v >> (24 - 8 * i));
}

/* the eTicket device certificate (2A90h) and the extended eTicket device key (3890h), the header's comment */
static void make_es(uint8_t *c, const cal0_es *es)
{
    uint8_t *cert = c + 0x2A90;
    be32(cert, 0x10005);
    memcpy(cert + 0x80, "Root-XSPE", 9);
    be32(cert + 0xC0, 1);
    char name[0x40];
    snprintf(name, sizeof name, "NX%016llx-0", (unsigned long long)es->device_id);
    memcpy(cert + 0xC4, name, strlen(name));
    memcpy(cert + 0x108, es->key->n, 256);
    be32(cert + 0x208, es->key->e);

    uint8_t *k = c + 0x3890, *p = k + 16;
    memcpy(k, es->iv, 16);
    memcpy(p, es->key->d, 256);
    memcpy(p + 0x100, es->key->n, 256);
    be32(p + 0x200, es->key->e);
    for (int i = 0; i < 8; i++)
        p[0x218 + i] = (uint8_t)(es->device_id >> (56 - 8 * i));
    aes128 a;
    aes128_init(&a, es->kek);
    aes128_gmac(&a, es->iv, p, 0x220, k + 0x230);
    aes128_ctr(&a, es->iv, p, 0x220);
}

void cal0_make(uint8_t *c, const cal0_es *es)
{
    memset(c, 0, CAL0_SIZE);
    if (es)
        make_es(c, es);
    memcpy(c + 0x40, "MP_00_01_00_00", 14);
    w32(c + 0x80, 1);
    w32(c + 0x84, 0);
    memcpy(c + 0x88, "US", 2);
    static const uint8_t wlan[6] = {0x02, 0, 0, 0, 0, 0x01}, bd[6] = {0x02, 0, 0, 0, 0, 0x02};
    memcpy(c + 0x210, wlan, 6);
    memcpy(c + 0x220, bd, 6);
    for (int a = 0; a < 3; a++) {
        w16(c + 0x238 + 2 * a, 0x4000);
        w16(c + 0x248 + 2 * a, 0x343B);
    }
    memcpy(c + 0x250, "XAW00000000000", 14);
    w32(c + 0xAD0, 0x800);
    memcpy(c + 0x2CE0, "XSPE00000000", 12);
    w32(c + 0x3510, 1);
    w32(c + 0x3740, 1);
    c[0x3D60] = 0x10;
    c[0x3D61] = 0x00;
    c[0x3D62] = 0x09;
    rgba(c + 0x4220, 0x0F, 0x0F, 0x0F);
    rgba(c + 0x4230, 0x0F, 0x0F, 0x0F);
    rgba(c + 0x4240, 0x82, 0x82, 0x82);
    rgba(c + 0x4250, 0x82, 0x82, 0x82);
    rgba(c + 0x4260, 0x82, 0x82, 0x82);
    c[0x42F0] = 1;

    for (int i = 0; crc_blocks[i] != 0x4350; i++) {
        uint16_t o = crc_blocks[i], e = block_end(i);
        w16(c + e - 2, cal0_crc16(c + o, (uint32_t)(e - 2 - o)));
    }
    for (size_t i = 0; i < sizeof sha_blocks / sizeof sha_blocks[0]; i++)
        sha256(c + sha_blocks[i].data, sha_blocks[i].size, c + sha_blocks[i].hash);

    memcpy(c, "CAL0", 4);
    w32(c + 4, 7);
    w32(c + 8, CAL0_BODY_SIZE);
    w16(c + 0xC, 0);
    w16(c + 0xE, 1);
    w16(c + 0x1E, cal0_crc16(c, 0x1E));
    sha256(c + 0x40, CAL0_BODY_SIZE, c + 0x20);
}

void calf_make(uint8_t *out, uint32_t size)
{
    memset(out, 0, CALF_META);
    const uint32_t secs = size / 512, spc = 4, rsv = 1, roots = 512, rootsecs = roots * 32 / 512;
    /* the FAT's size: enough 12-bit entries for the clusters left after it */
    uint32_t fatsecs = 1;
    while ((((secs - rsv - 2 * fatsecs - rootsecs) / spc + 2) * 3 + 1) / 2 > fatsecs * 512)
        fatsecs++;
    uint8_t *b = out;
    b[0] = 0xEB;
    b[1] = 0x3C;
    b[2] = 0x90;
    memcpy(b + 3, "XSPE    ", 8);
    w16(b + 11, 512);
    b[13] = (uint8_t)spc;
    w16(b + 14, rsv);
    b[16] = 2;
    w16(b + 17, roots);
    w16(b + 19, secs < 0x10000 ? secs : 0);
    b[21] = 0xF8;
    w16(b + 22, fatsecs);
    w16(b + 24, 63);
    w16(b + 26, 255);
    w32(b + 32, secs < 0x10000 ? 0 : secs);
    b[36] = 0x80;
    b[38] = 0x29;
    w32(b + 39, 0x58535045); /* "XSPE" */
    memcpy(b + 43, "CALIBRATION", 11);
    memcpy(b + 54, "FAT12   ", 8);
    b[510] = 0x55;
    b[511] = 0xAA;
    for (int f = 0; f < 2; f++) {
        uint8_t *fat = out + 512 * (rsv + f * fatsecs);
        fat[0] = 0xF8;
        fat[1] = 0xFF;
        fat[2] = 0xFF;
    }
    uint8_t *root = out + 512 * (rsv + 2 * fatsecs);
    memcpy(root, "CALIBRATION", 11);
    root[11] = 0x08;
}
