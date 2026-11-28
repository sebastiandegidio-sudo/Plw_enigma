#!/bin/bash
# Baut das TROEDLY-Erklärvideo: Musik erzeugen, Bilder rendern, zusammenfügen.
# Braucht Node mit Playwright, ffmpeg, Python mit numpy und scipy.
set -e
cd "$(dirname "$0")"
LEN=$(node -e "const{chromium}=require('playwright');(async()=>{const b=await chromium.launch(),p=await b.newPage();await p.goto('file://'+process.cwd()+'/index.html?render=1');await p.waitForFunction('window.READY');console.log((await p.evaluate('LEN')).join(','));await b.close()})()")
python3 music.py .music.wav "$LEN"
node render.js land .video_land.mp4
ffmpeg -v error -y -i .video_land.mp4 -i .music.wav -c:v copy -af volume=-9dB -c:a aac -b:a 160k -movflags +faststart -shortest TROEDLY_Erklaervideo.mp4
rm .video_land.mp4 .music.wav
ls -la *.mp4
