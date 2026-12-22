import subprocess
from pathlib import Path
root=Path(__file__).resolve().parents[1]
r=subprocess.run(['godot','--path',str(root),'--script','res://tests/render_kitchen_props.gd'],capture_output=True,text=True,timeout=40)
print(r.stdout)
if r.returncode:
 print(r.stderr)
raise SystemExit(r.returncode)
