"""Prints the final messages or the tool calls of turn files. usage: show.py final|cmds <turn.jsonl>..."""
import json,sys
for f in sys.argv[2:]:
    print("\n########",f[-14:])
    for l in open(f):
        try:m=json.loads(l)
        except ValueError:continue
        if m.get("type")=="assistant":
            for b in m["message"]["content"]:
                if b["type"]=="tool_use" and sys.argv[1]=="cmds": print("$$",b["name"],json.dumps(b["input"])[:1500])
        if m.get("type")=="result" and sys.argv[1]=="final": print(m.get("result"))
