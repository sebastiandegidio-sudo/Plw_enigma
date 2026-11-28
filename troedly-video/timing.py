"""Liest die Sprecherdateien audio/sNN.mp3, findet Satzpausen und schreibt timing.js
(Szenenlängen in Takten und Untertitel-Zeiten passend zur Stimme)."""
import json, math, re, subprocess, glob
BAR, OFF = 2.4, 0.8
html = open('index.html').read()
scenes = [re.findall(r"\[[\d.]+,[\d.]+,'([^']+)'\]", m) for m in re.findall(r"caps:\[(.*?)\]\}", html, re.S)]
out = []
for i, caps in enumerate(scenes):
    f = f'audio/s{i:02d}.mp3'
    dur = float(subprocess.check_output(['ffprobe', '-v', 'error', '-show_entries', 'format=duration', '-of', 'csv=p=0', f]))
    log = subprocess.run(['ffmpeg', '-hide_banner', '-i', f, '-af', 'silencedetect=noise=-35dB:d=0.22', '-f', 'null', '-'], capture_output=True, text=True).stderr
    ends = [float(x) for x in re.findall(r'silence_end: ([\d.]+)', log)]
    starts = [float(x) for x in re.findall(r'silence_start: ([\d.]+)', log)]
    pauses = [(s, e) for s, e in zip(starts, ends) if e < dur - 0.3]
    total = sum(len(c) for c in caps)
    t0, acc, used = [0.0], 0, set()
    for c in caps[:-1]:
        acc += len(c)
        guess = dur * acc / total
        best = min(range(len(pauses)), key=lambda k: abs(pauses[k][1] - guess) + (99 if k in used else 0)) if pauses else None
        if best is not None and abs(pauses[best][1] - guess) < 1.6:
            used.add(best); t0.append(pauses[best][1] - 0.08)
        else:
            t0.append(guess)
    cs = []
    for k, s in enumerate(t0):
        e = t0[k + 1] - 0.12 if k + 1 < len(t0) else dur + 0.45
        cs.append([round(OFF + s, 2), round(e - s, 2)])
    bars = math.ceil((OFF + dur + (1.6 if i == len(scenes) - 1 else 0.55)) / BAR)
    out.append({'bars': bars, 'audio': round(dur, 2), 'caps': cs})
    print(i, bars, round(dur, 1), cs)
open('timing.js', 'w').write('window.TIMING=' + json.dumps(out) + ';\n')
print('gesamt', sum(o['bars'] for o in out) * BAR, 's')
