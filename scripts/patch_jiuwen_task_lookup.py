#!/usr/bin/env python3
from pathlib import Path
import sys
if len(sys.argv) != 2:
    raise SystemExit("Usage: patch_jiuwen_task_lookup.py PATH_TO_TASK_CPP")
p = Path(sys.argv[1])
text = p.read_text(encoding="utf-8")
old = (
    "        if (iter != callId2TaskOutput.end()) {\n"
    "            LOG(ERROR) << \"[React-Task] can't find ]\" << subTask.callId << \"'s output\";\n"
    "            continue;\n"
    "        }"
)
new = (
    "        if (iter == callId2TaskOutput.end()) {\n"
    "            LOG(ERROR) << \"[React-Task] can't find \" << subTask.callId << \"'s output\";\n"
    "            continue;\n"
    "        }"
)
if old not in text:
    if new in text:
        print("already patched:", p)
        raise SystemExit(0)
    raise SystemExit(f"pattern not found in {p}")
p.write_text(text.replace(old, new, 1), encoding="utf-8")
print("patched:", p)
