#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
# Copyright (c) 2026 rtzor (Palimbit).
"""Boot configuration crossing (tests/sb_mister_configuration_tb.sv).

Needs Icarus Verilog only, no firmware. The mutant releases the card reset
after four sound clocks, and must fail."""
import argparse
from pathlib import Path
import subprocess

ROOT = Path(__file__).resolve().parents[1]
SOURCES = ['rtl/mister/sb_mister_pcs86.sv', 'rtl/mister/sb_pcs86_bus.sv', 'rtl/mister/sb_cdc_request.sv',
           'rtl/mister/sb_mister_ioctl.sv', 'rtl/mister/sb_mister_endpoint.sv', 'rtl/mister/sb_cms_scale.sv',
           'tests/sb_mister_configuration_tb.sv']
MUTANT = ('sound_bus_n=bus_sync[5]', 'sound_bus_n=bus_sync[3]')


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument('--output', type=Path, required=True)
    p.add_argument('--iverilog', default='iverilog')
    p.add_argument('--vvp', default='vvp')
    a = p.parse_args()
    a.output.mkdir(parents=True, exist_ok=False)
    bridge = next(ROOT.glob('rtl/**/sb_opl_request_bridge.sv'))
    for name in ('rtl', 'mutant'):
        work = a.output / name
        work.mkdir()
        files = []
        for source in [ROOT / s for s in SOURCES] + [bridge]:
            text = source.read_text(encoding='utf-8')
            if name == 'mutant' and source.name == 'sb_mister_pcs86.sv':
                assert text.count(MUTANT[0]) == 1
                text = text.replace(*MUTANT)
            (work / source.name).write_text(text, encoding='utf-8')
            files.append(str(work / source.name))
        subprocess.run([a.iverilog, '-g2012', '-s', 'sb_mister_configuration_tb', '-o', str(work / 'test.vvp'), *files], check=True)
        r = subprocess.run([a.vvp, '-n', str(work / 'test.vvp')], capture_output=True, text=True, timeout=120)
        log = r.stdout + r.stderr
        (work / 'run.log').write_text(log)
        line = next((x for x in log.splitlines() if x.startswith(('PASS', 'FAIL'))), 'no result')
        print(name, line)
        assert line.startswith('PASS' if name == 'rtl' else 'FAIL configuration crossing'), log
    print('PASS boot configuration crossing: the card takes whole values, the short reset is rejected')


if __name__ == '__main__':
    main()
