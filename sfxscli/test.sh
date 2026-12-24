#!/bin/sh
# sfxscli test: the standard words (version, help pages, a wrong word, exit codes) and the exact bytes of the WAV files of the three songs in examples/ (their md5 are
# the ones that the engine's own tests and its independent Python model agree with, the same on ARM64, x86-64 and Windows).
set -u
cd "$(dirname "$0")"
sh build.sh >/dev/null
A="$PWD/_out/sfxscli"
mkdir -p _out
fail() { echo "sfxscli test: $1"; exit 1; }
[ "$("$A" --version)" = "sfxscli $(cat VERSION)" ] || fail "--version"
"$A" help render | grep -q "^USAGE" || fail "help render has a USAGE part"
"$A" help render | grep -q "^EXAMPLES" || fail "help render has an EXAMPLES part"
"$A" rendr examples/one_note.trk 2> _out/err.txt; [ $? -eq 2 ] || fail "a wrong word is exit 2"
grep -q "did you mean:  sfxscli render" _out/err.txt || fail "did you mean"
"$A" render nofile.trk -o _out/x.wav 2> _out/err.txt; [ $? -eq 1 ] || fail "a missing file is exit 1"
check() { "$A" render "examples/$1.trk" -o "_out/$1.wav" > /dev/null || fail "render $1"; [ "$(md5sum "_out/$1.wav" | cut -d' ' -f1)" = "$2" ] || fail "the WAV file of $1 is not the expected one"; }
check fast_saw bb4086aac821128d1ac0d38817528c97
check one_note 9d18c80aa4c496569edf36fef681cb8a
check two_voices cda99ef100c596491897bfa520201d7a
"$A" info examples/fast_saw.trk | grep -q "22050 Hz" || fail "info of a song"
# fx: effects on a mono WAV (made here by hand: 16 samples of 1000, little-endian 16-bit, rate 8000)
python3 - <<'PY'
import struct
n=16; d=b''.join(struct.pack('<h',1000) for _ in range(n))
open('_out/fx_in.wav','wb').write(b'RIFF'+struct.pack('<I',36+len(d))+b'WAVEfmt '+struct.pack('<IHHIIHH',16,1,1,8000,16000,2,16)+b'data'+struct.pack('<I',len(d))+d)
PY
"$A" fx _out/fx_in.wav -o _out/fx_out.wav --gain 50 > /dev/null || fail "fx --gain"
python3 - <<'PY' || fail "fx --gain 50: every sample must be 500 and the file a valid WAV of 16 samples at 8000 Hz"
import struct,wave
w=wave.open('_out/fx_out.wav'); d=struct.unpack('<%dh'%w.getnframes(),w.readframes(w.getnframes()))
assert w.getframerate()==8000 and w.getnframes()==16 and set(d)=={500},d
PY
"$A" fx _out/fx_in.wav -o _out/fx_out2.wav --echo 4,50,100 > /dev/null || fail "fx --echo"
python3 - <<'PY' || fail "fx --echo 4,50,100 on a flat 1000: sample 3 is 1000, sample 4 is 1500 (1000 + 1000 * 50 / 100)"
import struct,wave
w=wave.open('_out/fx_out2.wav'); d=struct.unpack('<%dh'%w.getnframes(),w.readframes(w.getnframes()))
assert d[3]==1000 and d[4]==1500,d
PY
"$A" fx _out/fx_in.wav -o _out/fx_out3.wav --bitcrush 8 --reverse > /dev/null || fail "fx --bitcrush --reverse"
python3 - <<'PY' || fail "fx --bitcrush 8: 1000 becomes 768 (1000 >> 8 << 8)"
import struct,wave
w=wave.open('_out/fx_out3.wav'); d=struct.unpack('<%dh'%w.getnframes(),w.readframes(w.getnframes()))
assert set(d)=={768},d
PY
"$A" fx _out/fx_in.wav -o _out/fx_sp.wav --speed 200 > /dev/null || fail "fx --speed 200"
python3 - <<'PY' || fail "fx --speed 200 on 16 samples gives 8 samples at 8000 Hz (all 1000: a flat signal stays flat)"
import struct,wave
w=wave.open('_out/fx_sp.wav'); d=struct.unpack('<%dh'%w.getnframes(),w.readframes(w.getnframes()))
assert w.getframerate()==8000 and w.getnframes()==8 and set(d)=={1000},d
PY
"$A" fx _out/fx_in.wav -o _out/fx_sp2.wav --speed 50 > /dev/null || fail "fx --speed 50"
python3 - <<'PY' || fail "fx --speed 50 on 16 samples gives 32 samples"
import wave
assert wave.open('_out/fx_sp2.wav').getnframes()==32
PY
"$A" fx _out/fx_in.wav -o _out/x.wav --speed 900 2> _out/err.txt; [ $? -eq 2 ] || fail "fx --speed 900 is exit 2"
# fx on a stereo file: each channel on its own (left 1000, right 2000, 8 frames)
python3 - <<'PY'
import struct
fr=8; d=b''.join(struct.pack('<hh',1000,2000) for _ in range(fr))
open('_out/fx_st.wav','wb').write(b'RIFF'+struct.pack('<I',36+len(d))+b'WAVEfmt '+struct.pack('<IHHIIHH',16,1,2,8000,32000,4,16)+b'data'+struct.pack('<I',len(d))+d)
PY
"$A" fx _out/fx_st.wav -o _out/fx_st2.wav --gain 50 > /dev/null || fail "fx on a stereo file"
python3 - <<'PY' || fail "fx --gain 50 on a stereo file: left 500, right 1000, 2 channels, 8 frames"
import struct,wave
w=wave.open('_out/fx_st2.wav'); d=struct.unpack('<%dh'%(w.getnframes()*w.getnchannels()),w.readframes(w.getnframes()))
assert w.getnchannels()==2 and w.getnframes()==8 and set(d[0::2])=={500} and set(d[1::2])=={1000},(w.getnchannels(),d)
PY
"$A" fx _out/fx_st.wav -o _out/fx_st3.wav --speed 200 > /dev/null || fail "fx --speed on a stereo file"
python3 - <<'PY' || fail "fx --speed 200 on a stereo file: 4 frames, the channels stay apart (1000 and 2000)"
import struct,wave
w=wave.open('_out/fx_st3.wav'); d=struct.unpack('<%dh'%(w.getnframes()*w.getnchannels()),w.readframes(w.getnframes()))
assert w.getnchannels()==2 and w.getnframes()==4 and set(d[0::2])=={1000} and set(d[1::2])=={2000},(w.getnframes(),d)
PY
# --reverb on an impulse (1000 at 0, 32 samples): lines 4, 6, 10, feedback 50, mix 100: samples 4 and 6 are 166, sample 8 is 83
python3 - <<'PY'
import struct
n=32; d=b''.join(struct.pack('<h',1000 if i==0 else 0) for i in range(n))
open('_out/fx_imp.wav','wb').write(b'RIFF'+struct.pack('<I',36+len(d))+b'WAVEfmt '+struct.pack('<IHHIIHH',16,1,1,8000,16000,2,16)+b'data'+struct.pack('<I',len(d))+d)
PY
"$A" fx _out/fx_imp.wav -o _out/fx_rv.wav --reverb 4,6,10,50,100 > /dev/null || fail "fx --reverb"
python3 - <<'PY' || fail "fx --reverb 4,6,10,50,100 on an impulse: 1000, then 166 at 4 and 6, 83 at 8, 166 at 10, 125 at 12"
import struct,wave
w=wave.open('_out/fx_rv.wav'); d=struct.unpack('<%dh'%w.getnframes(),w.readframes(w.getnframes()))
assert (d[0],d[3],d[4],d[6],d[8],d[10],d[12])==(1000,0,166,166,83,166,125),d[:14]
PY
"$A" fx _out/fx_imp.wav -o _out/x.wav --reverb 1,2,3 2> _out/err.txt; [ $? -eq 2 ] || fail "fx --reverb with 3 numbers is exit 2"
# --speed together with --reverse: a ramp 0 100 200 ... 1500 (16 samples), speed 200 gives 8 samples, reversed: the first is the last of the ramp (1500), the last is 0 (the reverse must use the new length)
python3 - <<'PY'
import struct
n=16; d=b''.join(struct.pack('<h',i*100) for i in range(n))
open('_out/fx_ramp.wav','wb').write(b'RIFF'+struct.pack('<I',36+len(d))+b'WAVEfmt '+struct.pack('<IHHIIHH',16,1,1,8000,16000,2,16)+b'data'+struct.pack('<I',len(d))+d)
PY
"$A" fx _out/fx_ramp.wav -o _out/fx_rr.wav --speed 200 --reverse > /dev/null || fail "fx --speed --reverse"
python3 - <<'PY' || fail "fx --speed 200 --reverse on a ramp: 8 samples, the first is 1500 and the last is 0"
import struct,wave
w=wave.open('_out/fx_rr.wav'); d=struct.unpack('<%dh'%w.getnframes(),w.readframes(w.getnframes()))
assert w.getnframes()==8 and d[0]==1500 and d[-1]==0,d
PY
"$A" fx _out/fx_in.wav 2> _out/err.txt; [ $? -eq 2 ] || fail "fx without -o is exit 2"
"$A" fx _out/fx_in.wav -o _out/x.wav --nope 3 2> _out/err.txt; [ $? -eq 2 ] || fail "fx with a wrong flag is exit 2"
"$A" fx --help | grep -q "^USAGE" || fail "fx --help has a USAGE part"
echo "sfxscli test: ok"
