#!/usr/bin/env python3
"""PvZ (com.ea.pvzfree.bv 3.19.0) ObjC header dumper."""
import sys, os
sys.path.insert(0, '/root/pvz')
sys.path.insert(0, '/root/xhs')
sys.path.insert(0, '/root/waapp')
import pvzdump_lib as xhsdump

BIN = '/root/pvz/pvz.bin'
OUT = sys.argv[2] if len(sys.argv) > 2 else '/var/minis/shared/pvz-headers-3.19.0'

if __name__ == '__main__':
    mode = sys.argv[1] if len(sys.argv) > 1 else 'test'
    if mode == 'test':
        d = xhsdump.Dumper(BIN, 'pvz', '3.19.0')
        nmap = d.collect()
        print('classes:', len(nmap))
        for k in ('NimbleMTXITunes', 'NimbleMTXITunesTransaction',
                  'NimbleMTXITunesTransactionObserver'):
            cvm = nmap.get(k)
            print('==== %s ==== %s' % (k, 'OK' if cvm else 'NOT FOUND'))
            if cvm:
                print(d.class_header(cvm, k)[:3000])
    elif mode == 'dump':
        n, c = xhsdump.dump_binary(BIN, OUT, 'pvz')
        print('DONE classes=%d cats=%d' % (n, c))