#!/bin/bash
# Baut das TROEDLY-Erklärvideo: Zeiten aus der Sprecherstimme, Musik, Bilder, Tonmischung.
# Braucht Node mit Playwright, ffmpeg, Python mit numpy und scipy.
# Sprecher: audio/s00.mp3 ... s13.mp3 (eine Datei je Szene). Ohne audio/ entsteht eine Fassung nur mit Musik.
set -e
cd "$(dirname "$0")"
[ -f audio/s00.mp3 ] && python3 timing.py > /dev/null || rm -f timing.js
INFO=$(node -e "const{chromium}=require('playwright');(async()=>{const b=await chromium.launch(),p=await b.newPage();await p.goto('file://'+process.cwd()+'/index.html?render=1');await p.waitForFunction('window.READY');console.log((await p.evaluate('LEN')).join(',')+' '+(await p.evaluate('ST')).join(','));await b.close()})()")
LEN=${INFO% *}; ST=${INFO#* }
python3 music.py .music.wav "$LEN"
node render.js land .video_land.mp4
if [ -f audio/s00.mp3 ]; then
  IN=""; FC=""; MIX=""; i=0
  for t in ${ST//,/ }; do
    f=$(printf "audio/s%02d.mp3" $i); ms=$(python3 -c "print(int(($t+0.8)*1000))")
    IN="$IN -i $f"; FC="$FC[$i:a]adelay=$ms:all=1[a$i];"; MIX="$MIX[a$i]"; i=$((i+1))
  done
  ffmpeg -v error -y $IN -filter_complex "$FC${MIX}amix=inputs=$i:normalize=0,loudnorm=I=-16:TP=-1.5:LRA=11[v]" -map "[v]" -ar 44100 .voice.wav
  ffmpeg -v error -y -i .video_land.mp4 -i .music.wav -i .voice.wav -filter_complex "[1:a]volume=-19dB[m];[2:a]apad[s];[m][s]amix=inputs=2:normalize=0:duration=first[a]" -map 0:v -map "[a]" -c:v copy -c:a aac -b:a 192k -movflags +faststart -shortest .master.mp4
else
  ffmpeg -v error -y -i .video_land.mp4 -i .music.wav -c:v copy -af volume=-9dB -c:a aac -b:a 160k -movflags +faststart -shortest .master.mp4
fi
# Fassung zum Weitergeben (Full HD, klein)
ffmpeg -v error -y -i .master.mp4 -vf "hqdn3d=2:2:4:4" -c:v libx264 -preset slow -crf 25 -pix_fmt yuv420p -c:a aac -b:a 128k -movflags +faststart TROEDLY_Erklaervideo.mp4
rm -f .video_land.mp4 .music.wav .voice.wav
ls -la TROEDLY_Erklaervideo.mp4
