"""make_patch.py OLD NEW OUT: the patch lib/services/patch.dart applies."""
import gzip, struct, sys
from bsdiff4 import core

old, new = (open(p, 'rb').read() for p in sys.argv[1:3])
controls, diff, extra = core.diff(old, new)
body = b'MDR1' + struct.pack('<qq', len(new), len(controls))
body += b''.join(struct.pack('<qqq', *c) for c in controls)
body += struct.pack('<q', len(diff)) + diff + extra
open(sys.argv[3], 'wb').write(gzip.compress(body, 9))
