# Notices and attribution

palimSoundBlaster is an independent Palimbit FPGA sound peripheral. Its
electrical reference is [Snark Barker by Eric Schlaepfer (TubeTime)](https://github.com/schlae/snark-barker).
Sound Blaster, Creative, Philips, SiDi, MiST and MiSTer identify compatibility
references or platforms; they do not imply affiliation, endorsement or certification.

## External cores and references

- **SAA1099 CMS:** Sorgelig, copyright 2016–2019. The upstream header credits
  `SAA1099.v` by Miguel Angel Rodriguez Jodar and SAASound by Dave Hooper.
  The card uses two unmodified instances from
  [SAM-Coupe_MiSTer](https://github.com/MiSTer-devel/SAM-Coupe_MiSTer/blob/9888045b41b0a9a51cf6a1c56dc7fde6d3e9d264/rtl/saa1099.sv),
  under GPL-2.0-or-later. The wrapper is project-authored; it does not replace
  upstream authorship. Revision and hashes: [CMS manifest](docs/cms-dependency.json).
- **JT8051:** Jose Tejada Gomez (Jotego), JTCORES, GPL-3.0-or-later. The core
  is consumed unmodified from [jotego/jtcores](https://github.com/jotego/jtcores).
  Revision and source records: [JT8051 manifest](config/jt8051-dependency.json).
- **OPL2:** Greg Taylor, [gtaylormb/opl2_fpga](https://github.com/gtaylormb/opl2_fpga/tree/e1abf4b83052be781d74b2e3e4c76bc641d7328e).
  Its headers also credit Robson Cozendey (Java OPL3) and Steffen Ohrendorf (C++ OPL3).
  Reviewed synthesizer files specify LGPL-3.0-or-later. The external preparation
  used in tests includes earlier adaptations; its existing interface/timer
  adapter specifies GPL-3.0-or-later. [Origin and adaptations](docs/opl.md).
- **Snark Barker:** Eric Schlaepfer (TubeTime). The reference project's README
  declares CC BY-SA 4.0. Hardware reference material and DSP firmware are not
  bundled or relicensed here. See the [reference inventory](docs/reference-inventory.json)
  and [firmware rights review](docs/licensing.md).
- **FFmpeg (comparison only):** the 4-bit, 2.6-bit and 2-bit ADPCM output of
  the card was compared with the ADPCM decoder of FFmpeg, run locally as a
  separate program, and FFmpeg's `adpcm.c` source was consulted to understand
  that comparison. No FFmpeg code is copied into or bundled with this
  component. Version and results: [fidelity validation](docs/fidelity-validation.json).

External cores are obtained separately and retain their own notices. The
Palimbit project name and root license do not imply ownership of or relicense
those cores. Retain applicable upstream notices and comply with the licenses
of included components when distributing an assembled design.

## Project code and adapted PCM

Copyright (c) 2026 rtzor (Palimbit). The project-authored files are licensed
under GPL-3.0-or-later; the full text is in [LICENSE](LICENSE) (also
[LICENSES/GPL-3.0.txt](LICENSES/GPL-3.0.txt)). That is the only license the
project is offered under.

During private development most project-authored modules, tests and tools
carried an MIT header and the root held an MIT text, while the compositions
were already GPL-3.0-or-later. No copy was distributed under MIT. On
15 December 2026 the copyright owner set GPL-3.0-or-later for everything. Dated
records and validation summaries keep the hashes of the files as they were
validated; those hashes therefore describe the earlier header bytes, not the
current terms.

Compact output modules and tests are adapted from Palimbit's own
`pcs86_card_audio_pcm.sv`, `pcs86_card_pcm_output.sv` and their testbenches in
Palimbit/OlivettiPCS86, commit `49ba3189dc6f9819de251aaa0f8ae1b090c6faa1`.
[Compact PCM provenance](docs/compact-pcm.md) records origins, hashes and renames.

## Distributing bitstreams

A synthesized bitstream (for example a MiSTer RBF) that includes JT8051 or the
GPL compositions is a combined work under GPL-3.0-or-later. Whoever distributes
it must offer the complete corresponding source, including the host core and
build scripts, and must not embed BIOS, DSP firmware or other material whose
redistribution rights have not been established. This repository does not
publish bitstreams.

## Excluded material

This source repository does not bundle external HDL, BIOS or DSP firmware,
original reference projects, manufacturer macromodels or downloaded tools.
The Creative and Anchor firmware used in local tests is not project-authored;
permission to redistribute it has not been established. Attribution alone does
not grant firmware redistribution rights.

[Licenses and dependencies](docs/licensing.md) identifies revisions, attribution
and distribution boundaries. These notices supplement, rather than replace,
upstream copyright and license notices.
