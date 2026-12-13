# src/lib/opus - the Opus decoder

Package `LIB.OPUS` (uses `CL`, `CORE` and `LIB`). A decoder of Opus packets ([RFC6716], with the changes of
[RFC8251]) to 16-bit PCM, in the static subset of [docs/lisp.md](../../../docs/lisp.md). It is not an area of every
build: `src/files.cmake` keeps its files in `XSPE_OPUS`, and a machine that decodes Opus loads them after
`XSPE_LIB`. The first user is hwopus (`src/os/horizon/service/audio.lisp`).

## What is normative

[RFC6716] section 1 makes the source of its Appendix A the definition, and the prose its explanation. Each part
here cites the section (what it does) and the function of Appendix A that the section names (how). The maintainer
chose the exactness: the decoder is bit-identical to the fixed-point build of Appendix A, as [RFC8251] patches it.
Its Q formats, its FFT and its SILK resampler are the reference's. It computes only in integers.

A C cast to 16 or 32 bits in the reference is a checked narrowing here (`fit` in `fixq.lisp`): the wraps of the
reference that RFC 8251 sections 6 and 7 fixed were bugs, so a value that does not fit traps in the tests. Only
the wraps that the reference asks for by name wrap.

## The contract

The forms below are the plan of the area. A form is here when the step that adds it is merged.

| Form | What it does |
|---|---|
| `(opus-init st rate channels)` | Prepare the decoder state `ST` for an output rate of 8, 12, 16, 24 or 48 kHz and 1 or 2 channels. The result is ok or `opus-e-bad-arg`. |
| `(opus-reset st)` | The state at the start of a stream ([RFC6716] 4.5.2). |
| `(opus-samples ea len rate)` | The samples per channel that the packet gives at `RATE`, from its TOC and frame count (3.1, 3.2). 0 for a malformed packet (3.4) or one above 120 ms. |
| `(opus-decode st ea len out max)` | Decode one packet of `LEN` bytes at `EA` into interleaved s16 little-endian samples at `OUT` (room for `MAX` samples a channel). The result is the samples a channel, or `opus-e-invalid-packet` (-4) or `opus-e-buffer-too-small` (-2), libopus's numbers, which hwopus maps to its results. |
| `(opus-final-range st)` | The range decoder's final state after the last packet (4.1). The tests use it. |
| `(opus-ms-init ms pool rate channels streams coupled map-ea)` | Prepare the multistream state `MS` for 1 to 255 output channels, `STREAMS` streams of which the first `COUPLED` are stereo, and the mapping of [RFC7845] 5.1.1 (`CHANNELS` bytes at `MAP-EA`; 255 is silence). Stream s decodes with decoder `(aref pool (aref (oms-dec ms) s))`: the caller puts the indexes there first. The result is ok or `opus-e-bad-arg` (no stream, more coupled streams than streams, `STREAMS + COUPLED` above 255, a source past the streams, or a bad rate). |
| `(opus-ms-decode ms pool ea len out max)` | Decode one multistream packet (each stream but the last self-delimited, [RFC6716] Appendix B) into interleaved s16 samples of each output channel. The results are those of `opus-decode`. A stream of another length than the first is `opus-e-invalid-packet`. |
| `(opus-ms-reset ms pool)`, `(opus-ms-final-range ms pool)` | The reset of each stream, and the XOR of their final ranges. |

The user owns each decoder's state (a `defstruct`). The packet and the output are in guest memory.

A multistream state does not hold its decoders. One decoder is 87 KB in C (CELT 48 KB, SILK 22 KB, the frame
buffers 17 KB), so 255 of them would be 22 MB in each state. The user keeps one pool of decoders for all its
states, of the size that it needs (hwopus: `src/os/horizon/service/audio.lisp`), and gives each state the indexes
of its streams' decoders. The state keeps 255 indexes, the most streams that [RFC7845] allows.

Limits, said here once:

- A lost packet (`LEN` 0) is refused with `opus-e-invalid-packet`. The packet loss concealment of [RFC6716] 4.4
  (`celtplc.lisp`, `silkplc.lisp`) runs only where a normal stream needs it: a change between CELT-only and SILK
  or hybrid with no redundant frame (4.5.2) conceals 2.5 or 5 ms of the frame before and fades it into the new
  frame.
- A frame of 0 or 1 byte inside a packet (DTX) gives silence for the frame's length. The reference conceals it
  with its PLC for the whole frame, after more losses than a transition has. A refusal can stop a game, and
  silence keeps the stream in step. Its final range is 0, as the reference's.
- The LBRR frames of SILK (forward error correction, 4.2.5) are parsed, so that the bits after them are read
  correctly, and are not decoded.

## The files

| File | Contents | [RFC6716] | Appendix A |
|---|---|---|---|
| `package.lisp` | the package | | |
| `fixq.lisp` | the fixed-point primitives, named and composed as the reference has them: SILK's `SMULWB`, `SMLAWB`, `SMULWW`, `RSHIFT_ROUND`, `DIV32_varQ`, `INVERSE32_varQ`, `lin2log`, `log2lin`; CELT's `MULT16_32_Q15`, `MULT32_32_Q31`, `PSHR32`, `celt_rcp`, `celt_sqrt`, `celt_rsqrt_norm`, `celt_log2`, `celt_exp2`, `celt_cos_norm`, `frac_div32`, `isqrt32`. `DB_SHIFT` is 10 and `SIG_SHIFT` 12 (`celt/arch.h`). | 1.1 | `silk/SigProc_FIX.h`, `silk/macros.h`, `silk/Inlines.h`, `celt/fixed_generic.h`, `celt/mathops.c` |
| `ecdec.lisp` | the range decoder: `ec-init`, `ec-decode`, `ec-decode-bin`, `ec-dec-update`, `ec-dec-bit-logp`, `ec-dec-icdf` (a table is an offset into an array of `u8`), `ec-dec-uint`, `ec-dec-bits`, `ec-tell`, `ec-tell-frac`. It reads the frame from the wide space. | 4.1 | `celt/entdec.c`, `celt/entcode.c`, `celt/entcode.h`, `celt/mfrngcod.h` |
| `packet.lisp` | the TOC byte (`toc-mode`, `toc-bandwidth`, `toc-frame-samples`, `toc-stereo`), the frames of a packet (`opus-parse`, with the self-delimited framing of Appendix B for multistream), `opus-samples`, and the result codes | 3.1, 3.2, 3.4, B | `opus_packet_parse_impl`, `parse_size`, `opus_packet_get_samples_per_frame`, `opus_packet_get_bandwidth`, `opus_decoder_get_nb_samples` in `src/opus_decoder.c` |
| `gen/silktab.lisp` | SILK's tables (Tables 4 to 53 that the decoder reads, the cosine table of the LSF conversion and the resampler's coefficients), made by `tools/isagen/opusgen.lisp` from the Appendix A source: one array for each element type (`*silk-u8*`, `*silk-s8*`, `*silk-s16*`) and the offset of each table | 4.2.7, 4.2.9 | `silk/tables_*.c`, `silk/pitch_est_tables.c`, `silk/table_LSF_cos.c`, `silk/resampler_rom.c` |
| `gen/celttab.lisp` | CELT's tables, made by `tools/isagen/opusgen.lisp` (`part=celt`) in the same form (`*celt-u8*`, `*celt-s8*`, `*celt-s16*`): the band edges, Table 57, `LOG2_FRAC_TABLE`, the pulse cache and its caps, `e_prob_model`, `eMeans`, the prediction coefficients, the ICDFs of the trim, spread and tapset, the TF select table, the window, and the twiddles and bit-reverse tables of the FFT and the MDCT | 4.3 | `celt/static_modes_fixed.h`, `celt/modes.c`, `celt/quant_bands.c`, `celt/rate.c`, `celt/celt.c` |
| `silkres.lisp` | the resampling of the SILK output to the output rate (copy, 2x all-pass, 2x then FIR, AR2 then FIR), with the delays of Table 54, and the regions of the SILK layer's 16-bit work array | 4.2.9 | `silk_resampler_init`, `silk_resampler`, `silk/resampler_private_*.c`, with [RFC8251] section 5 |
| `silkdec.lisp` | the SILK layer of an Opus frame: the state of each channel and its rate, the VAD and LBRR flags, the LBRR frames parsed and dropped, the stereo prediction weights and the mid-only flag, the side information of each SILK frame (frame type, gains, NLSF indices, interpolation, pitch lag and contour, LTP filters and scaling, seed), and `silk-decode`: a frame of each channel decoded, unmixed and resampled | 4.2.1 to 4.2.7.7 | `silk_Decode`, `silk_InitDecoder`, `silk_decode_frame`, `silk_decoder_set_fs`, `silk_init_decoder`, `silk_decode_indices`, `silk_NLSF_unpack`, `silk_stereo_decode_pred`, with [RFC8251] section 3 |
| `silkexc.lisp` | the pulses of the excitation: rate level, pulse counts, shell coding, LSBs and signs | 4.2.7.8.1 to 4.2.7.8.5 | `silk_decode_pulses`, `silk_shell_decoder`, `silk_decode_signs` |
| `silkpar.lisp` | the parameters of a SILK frame: the subframe gains, the NLSF vector (residuals, weights, stabilization, interpolation), the LPC coefficients (conversion, range limit, prediction gain limit), the pitch lags, the LTP filters and the LTP scaling | 4.2.7.4 to 4.2.7.6.3 | `silk_decode_parameters`, `silk_gains_dequant`, `silk_NLSF_decode`, `silk_NLSF_VQ_weights_laroia`, `silk_NLSF_stabilize`, `silk_NLSF2A`, `silk_bwexpander_32`, `silk_LPC_inverse_pred_gain`, `silk_decode_pitch`, with [RFC8251] sections 6 and 7 |
| `silksyn.lisp` | the excitation from the pulses, the LTP and LPC synthesis, and the stereo unmixing | 4.2.7.8.6, 4.2.7.9, 4.2.8 | `silk_decode_core`, `silk_LPC_analysis_filter`, `silk_stereo_MS_to_LR` |
| `silkplc.lisp` | the concealment of a SILK frame (the state kept from each good frame, the LTP and LPC synthesis of the extended frame, the fade-in of the next good frame) and the comfort noise | 4.4 | `silk/PLC.c`, `silk/CNG.c`, `silk_sum_sqr_shift`, `silk_bwexpander` |
| `celtdec.lisp` | the CELT decoder's state (the energies of the frame before and their history, the post-filter), its init and reset, and a CELT frame's symbols in the order of Table 56: silence, the post-filter, the transient and intra flags, the TF changes, the spreading, the boosts and the trim | 4.3, 4.3.1, 4.3.4.5, 4.3.7.1 | `celt_decode_with_ec`, `tf_decode`, `init_caps`, `opus_custom_decoder_init`, `OPUS_RESET_STATE` in `celt/celt.c` |
| `celtnrg.lisp` | the energy envelope: the Laplace decoder, the coarse energy with its prediction in time and frequency, the fine energy and the last fine bits | 4.3.2 | `ec_laplace_decode` in `celt/laplace.c`, `unquant_coarse_energy`, `unquant_fine_energy`, `unquant_energy_finalise` in `celt/quant_bands.c`, with [RFC8251] section 8 |
| `celtalo.lisp` | the bit allocation: the rows of Table 57 with the boosts, the trim and the caps, the interpolation, the skips, the intensity band and the dual stereo flag, and the split into fine energy and shape; the pulses of a band from its bits and back | 4.3.3 | `compute_allocation`, `interp_bits2pulses` in `celt/rate.c`, `get_pulses`, `bits2pulses`, `pulses2bits` in `celt/rate.h` |
| `celtpvq.lisp` | the shapes: the bands and their splits (the angle and the division of the bits), the PVQ codewords decoded to pulses and normalized, the spreading, the Haar and Hadamard transforms of the TF change, mid and side with the stereo merge, intensity and dual stereo, the sign of a band of one bin, and the folding of the bands with no pulse | 4.3.4 | `quant_all_bands`, `quant_band`, `compute_qn`, `bitexact_cos`, `bitexact_log2tan`, `haar1`, `deinterleave_hadamard`, `interleave_hadamard`, `stereo_merge` in `celt/bands.c` (with [RFC8251] section 9), `alg_unquant`, `exp_rotation`, `renormalise_vector` in `celt/vq.c`, `decode_pulses` in `celt/cwrs.c` |
| `celtsyn.lisp` | the synthesis: anti-collapse, the amplitudes and the denormalization, the inverse MDCT (an FFT of radix 2, 3, 4 and 5 between two rotations, the window and the overlap-add), the post-filter with its cross-fade, and the de-emphasis to 16-bit samples at the output rate | 4.3.5, 4.3.6, 4.3.7 | `anti_collapse`, `denormalise_bands` in `celt/bands.c`, `log2Amp` in `celt/quant_bands.c`, `clt_mdct_backward` in `celt/mdct.c`, `opus_ifft` in `celt/kiss_fft.c`, `compute_inv_mdcts`, `comb_filter`, `deemphasis` in `celt/celt.c` |
| `celtplc.lisp` | the concealment of a CELT frame: from the pitch for a CELT-only stream (the pitch search, the LPC of each channel, the last period repeated with its decay, the TDAC and the post-filter of the overlap), with noise at the energies of the bands for a hybrid stream | 4.4 | `celt_decode_lost` in `celt/celt.c`, `pitch_downsample`, `pitch_search`, `find_best_pitch` in `celt/pitch.c`, `_celt_lpc`, `celt_fir`, `celt_iir`, `_celt_autocorr` in `celt/celt_lpc.c` |
| `opusdec.lisp` | the decoder: its state, `opus-init`, `opus-reset`, `opus-decode` and `opus-decode-native` (the frames of a packet, self-delimited or not, into the channels that a map gives: SILK-only, hybrid and CELT-only frames, the redundant CELT frames and their fades, the silent CELT frame after a hybrid frame, and the concealment and fade of a change to or from CELT-only), `opus-final-range` | 4, 4.5 | `opus_decoder_init`, `opus_decode_native`, `opus_decode_frame`, `smooth_fade` in `src/opus_decoder.c` |
| `opusms.lisp` | the multistream decoder: its state (the layout, the mapping and the indexes of its decoders in the user's pool), `opus-ms-init`, `opus-ms-decode`, `opus-ms-reset`, `opus-ms-final-range` | B; [RFC7845] 5.1.1 | `opus_multistream_decoder_init`, `validate_layout`, `opus_multistream_decode_native`, `get_left_channel`, `get_right_channel`, `get_mono_channel`, `opus_multistream_decoder_ctl` in `src/opus_multistream.c` |

## Tests

`tests/lib/opus/` (`tests.cmake`):

- `opus_fixq`: each exact primitive against its rational meaning, on the edges of its operands' widths and on
  random operands; each approximation over its whole domain or on random operands, with the error bound that the
  reference's comments give, and an FNV-1a hash of its results. The hashes are those of the same operands through
  the Appendix A code.
- `opus_framing`: the mode, bandwidth and frame size of each of the 32 configurations, then packets made in the
  wide space for each framing code and each rule of [RFC6716] 3.4 ([R1] to [R7]), with padding (also the
  [RFC8251] section 4 cases) and self-delimited framing, and `opus-samples`. Its golden lines are those of
  `opus_packet_parse_impl` and `opus_decoder_get_nb_samples` of Appendix A on the same packets.
- `opus_ecround`: 20000 rounds of random symbols of each kind, coded by `tests/lib/opus/ecenc.lisp` (a port of
  `celt/entenc.c`, for the tests only) into buffers of random size and decoded. Each symbol, `ec_tell` after it
  and the final range must be the encoder's. The hash of the `ec_tell_frac` values and final ranges is that of the
  same rounds through `entenc.c` and `entdec.c`.
- With `-DXSPE_OPUS_VECTORS=ON` (`cmake/opus.cmake` fetches [RFC6716] and [OPUSVEC] into the package cache):
  - `opus_vectors_sha1`: the 36 vector files against the SHA-1s of [RFC8251] section 11.
  - `opus_compare_self`: `opus_compare.c`, built from the Appendix A source that the configure extracts as A.1 says,
    gives quality 100 for a vector against itself.
  - `opus_bitread`: the `.bit` reader of the tests (`bitfile.lisp`) on the twelve vectors.
  - `opus_vecmodes`: each packet of the twelve vectors through `opus-parse`: the counts of modes, frame sizes,
    codes and frames, and none refused. The samples at 48 kHz of each vector are the samples of its `.dec` file.
  - `opus_range` (`range.lisp`): each packet of the twelve vectors through `opus-decode` at 48 kHz in stereo.
    Each of the 20075 packets (SILK-only, hybrid and CELT-only, with and without a redundant CELT frame) ends
    with the encoder's final range from the `.bit` file.
  - `opus_vectors` (`vectors.cmake`, `decode.lisp`): the twelve vectors through `opus-decode` at
    8, 12, 16, 24 and 48 kHz, mono and stereo, as `run_vectors.sh` of Appendix A runs `opus_demo`. Each case
    gives the encoder's final range on every packet, and its PCM goes to `opus_compare` against the vector's
    `.dec` and `m.dec` files. The golden file keeps each quality and the SHA-1 of each PCM: those of `opus_demo`
    of the fixed-point build of Appendix A with the [RFC8251] changes, on the same vectors (all 120 cases are
    bit-identical). The `.dec` files come from the float build, so the qualities are below 100 except for
    stereo at 48 kHz. In 16 cases (vectors 5, 6, 7 and 8, mono at some
    rates, and vector 7 in stereo too) the PCM fails against the `m.dec` file and passes against the `.dec`
    file, as the reference's PCM does: the `m.dec` set is for the change of [RFC8251] section 10, which this
    decoder (as the reference here) does not have. Each case passes against one of the two sets, as section 11
    asks.
  - `opus_transitions` (the same scripts): in the twelve vectors, each change between CELT-only and SILK or
    hybrid has a redundant frame, so none conceals the frame before. Two streams joined from packets of the
    vectors at test time (no packet is in the repository, only the vectors, the first packets and the counts)
    have 15 such changes: CELT-only to and from SILK-only and hybrid, mono and stereo, in frames of 20 ms and of
    2.5 ms. The golden SHA-1s are those of `opus_demo` of the fixed-point reference on the same joined streams
    (all 20 cases are bit-identical).
  - `opus_ms` (`ms.cmake`, `msdec.lisp`): multistream packets made at test time from packets of the vectors (each
    stream but the last put in the self-delimited framing), in five layouts: 4 streams (2 stereo) into 6 channels at
    48 and 16 kHz, two mono streams with their channels swapped, one stereo stream into 4 channels with a channel
    twice and a silent one, and 255 mono streams. Each packet's final range must be the XOR of the encoders', and
    each output channel must be its source from a single decoder of the same stream. The golden SHA-1s and the
    results of the refusals are those of `opus_multistream_decode` of the fixed-point reference on the same packets
    (a packet of length 0 is the one difference: the reference conceals it).
  - `opus_silk_regen` and `opus_celt_regen`: `gen/silktab.lisp` and `gen/celttab.lisp` against a fresh run of
    `tools/isagen/opusgen.lisp` on the extracted source.
