#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
# Copyright (c) 2026 rtzor (Palimbit).
"""DMA cycle whose DRQ the card has withdrawn (tests/sb_mister_lost_drq_tb.sv).

Needs Icarus Verilog only, no firmware. The mutant puts back the endpoint
that waited for DRQ, and must fail."""
import argparse
from pathlib import Path
import subprocess

ROOT = Path(__file__).resolve().parents[1]
SOURCES = ['rtl/mister/sb_pcs86_bus.sv', 'rtl/mister/sb_cdc_request.sv', 'rtl/mister/sb_mister_endpoint.sv',
           'rtl/card/sb_card_bridge.sv', 'tests/sb_mister_lost_drq_tb.sv']
MUTANT = ('fire_cpu || fire_dma || lost_dma;', 'fire_cpu || fire_dma;')


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument('--output', type=Path, required=True)
    p.add_argument('--iverilog', default='iverilog')
    p.add_argument('--ivl-base', help='iverilog -B directory, if not the default')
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
            if name == 'mutant' and source.name == 'sb_mister_endpoint.sv':
                assert text.count(MUTANT[0]) == 1
                text = text.replace(*MUTANT)
            (work / source.name).write_text(text, encoding='utf-8')
            files.append(str(work / source.name))
        base = ['-B', a.ivl_base] if a.ivl_base else []
        subprocess.run([a.iverilog, *base, '-g2012', '-s', 'sb_mister_lost_drq_tb', '-o', str(work / 'test.vvp'), *files], check=True)
        r = subprocess.run([a.vvp, '-n', str(work / 'test.vvp')], capture_output=True, text=True, timeout=60)
        log = r.stdout + r.stderr
        (work / 'run.log').write_text(log)
        line = next((x for x in log.splitlines() if x.startswith(('PASS', 'FAIL'))), 'no result')
        print(name, line)
        if name == 'rtl':
            assert r.returncode == 0 and line.startswith('PASS lost DRQ'), log
        else:
            assert r.returncode != 0 and 'DACK cycle ends' in line, log
    print('PASS lost DRQ: fixed endpoint passes, waiting endpoint rejected')


if __name__ == '__main__':
    main()
