"""Manual Acer IR stream test. No images are written to disk."""
import pathlib, subprocess, statistics, resource
resource.setrlimit(resource.RLIMIT_CORE, (0, 0))
devices = [p.name for p in pathlib.Path('/sys/class/video4linux').glob('video*')
           if 'ACER IR' in (p/'name').read_text() and (p/'index').read_text().strip() == '0']
if len(devices) != 1:
    raise SystemExit('未找到唯一的 ACER IR 视频节点')
dev = '/dev/' + devices[0]
print(dev, '正在检查红外出帧，仅输出统计值', flush=True)
data = subprocess.run(['v4l2-ctl','-d',dev,'--set-fmt-video=width=640,height=360,pixelformat=GREY',
                       '--stream-mmap=3','--stream-skip=5','--stream-count=24','--stream-to=-'],
                       check=True, timeout=8, stdout=subprocess.PIPE).stdout
size = 640 * 360
if len(data) != 24 * size:
    raise SystemExit('帧长度不符合预期')
frames = [data[i:i+size:17] for i in range(0,len(data),size)]
means = [statistics.mean(f) for f in frames]
print(f'24 frames, mean range {min(means):.1f}–{max(means):.1f}/255, median pixel SD {statistics.median(map(statistics.pstdev, frames)):.1f}')
