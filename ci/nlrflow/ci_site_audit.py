import sys
from pathlib import Path
from audit_docs import audit
if __name__=='__main__':
    s=audit(None,None,Path(sys.argv[1]),Path(sys.argv[2]))
    sys.exit(int(bool(s['site']['blocking_flags'] or s['site']['required_indexes_missing'])))
