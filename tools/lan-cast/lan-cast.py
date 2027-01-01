#!/usr/bin/env python3
"""局域网投屏。只在可信网络使用，传输为明文 HTTP。"""
from pathlib import Path
import re
import ipaddress
import json
import secrets
import socket
import subprocess
import sys
import threading
import time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

STYLE = """<!doctype html><meta charset=utf-8><title>局域网投屏</title>
<style>body{margin:0;background:#111820;color:#eef7ff;text-align:center;font:22px sans-serif}
main{padding:12vh 5vw}strong,button{color:#74ebc7;font:inherit;font-size:1.4em}
button{border:none;border-radius:12px;padding:12px 26px;background:#203535;cursor:pointer}
img{position:fixed;inset:0;width:100%;height:100%;object-fit:contain;background:black}</style>"""
SEND = STYLE + """
<main><h1>局域网投屏</h1><p>在大屏浏览器输入</p><strong>ADDRESS</strong><p>固定收藏地址（大屏支持 .local 时可用）<br>BOOKMARK</p>
<p>仅在可信网络使用。知道地址的人都能看，画面未加密。</p>
<button id="toggle">选择窗口或屏幕</button><p id="msg"></p></main>
<video muted hidden></video><canvas hidden></canvas>
<script>
const v=document.querySelector('video'), c=document.querySelector('canvas'),
b=document.querySelector('button'), msg=document.querySelector('#msg');
let stream;
async function stop(){
 b.disabled=true;
 if(stream)stream.getTracks().forEach(t=>t.stop());
 stream=null; v.srcObject=null;
 try{await fetch(location.pathname,{method:'POST',body:''})}catch{}
 b.textContent='选择窗口或屏幕';b.disabled=false;msg.textContent='已停止';
}
b.onclick=async()=>{
 if(stream)return stop();
 b.disabled=true;
 try{
  const s=stream=await navigator.mediaDevices.getDisplayMedia({video:true,audio:false});
  s.getVideoTracks()[0].onended=stop;
  v.srcObject=s;await v.play();
  b.disabled=false;b.textContent='停止投屏';msg.textContent='正在共享画面 · 无声音';
  const k=Math.min(1,1280/v.videoWidth,800/v.videoHeight);
  c.width=v.videoWidth*k;c.height=v.videoHeight*k;
  while(stream===s){
   c.getContext('2d').drawImage(v,0,0,c.width,c.height);
   const jpeg=await new Promise(r=>c.toBlob(r,'image/jpeg',.78));
   if(stream!==s)break;
   const res=await fetch(location.pathname,{method:'POST',body:jpeg});
   if(!res.ok)throw Error('传输失败');
   await new Promise(r=>setTimeout(r,100));
  }
 }catch(e){await stop();msg.textContent=e.message}
};
</script>"""
VIEW = STYLE + """
<main>等待电脑共享画面 · 点击全屏</main><img hidden>
<script>
var pic=document.querySelector('img'),last=0;
function next(){
 var frame=new Image();
 frame.onload=function(){pic.src=frame.src;pic.hidden=false;last=Date.now();setTimeout(next,95)};
 frame.onerror=function(){pic.hidden=true;setTimeout(next,450)};
 frame.src=location.pathname+'/frame?'+Date.now();
}
setInterval(function(){if(Date.now()-last>3000)pic.hidden=true},500);
document.onclick=function(){var d=document.documentElement;
 var f=d.requestFullscreen||d.webkitRequestFullscreen;if(f)f.call(d)};
next();
</script>"""

latest = (0, b'')

class Cast(BaseHTTPRequestHandler):
    def log_message(self, *args):
        pass

    def reply(self, data, kind='text/html; charset=utf-8'):
        self.send_response(200 if data else 204)
        self.send_header('Content-Type', kind)
        self.send_header('Content-Length', str(len(data)))
        self.send_header('Cache-Control', 'no-store')
        self.send_header('Referrer-Policy', 'no-referrer')
        self.send_header('Cross-Origin-Resource-Policy', 'same-origin')
        self.send_header('X-Frame-Options', 'DENY')
        self.end_headers()
        self.wfile.write(data)

    def do_GET(self):
        path = self.path.partition('?')[0]
        if self.server is control and path == sender:
            self.reply(SEND.replace('ADDRESS', address).replace('BOOKMARK', bookmark).encode())
        elif self.server is display and path == '/' and self.client_address[0] == screen:
            self.send_response(302)
            self.send_header('Location', viewer)
            self.send_header('Cache-Control', 'no-store')
            self.end_headers()
        elif self.server is display and path == viewer:
            self.reply(VIEW.encode())
        elif self.server is display and path == viewer + '/frame':
            stamp, data = latest
            self.reply(data if time.monotonic()-stamp < 2 else b'', 'image/jpeg')
        else:
            self.send_error(404)

    def do_POST(self):
        global latest
        if self.server is not control or self.path != sender or self.headers.get('Origin') != origin:
            return self.send_error(403)
        n = self.headers.get('Content-Length','')
        if not n.isdecimal() or len(n)>7 or int(n)>4000000:
            return self.send_error(413)
        data = self.rfile.read(int(n))
        latest = time.monotonic(), data
        self.reply(b'')

if __name__ == '__main__':
    links = json.loads(subprocess.check_output(['ip','-j','-4','addr','show','up']))
    interfaces = {a['local']: link['ifname'] for link in links for a in link['addr_info']}
    screen = None
    if '--screen' in sys.argv:
        screen = str(ipaddress.IPv4Address(sys.argv[sys.argv.index('--screen')+1]))
    if len(sys.argv)>1 and not sys.argv[1].startswith('--'):
        ip = str(ipaddress.IPv4Address(sys.argv[1]))
    else:
        ip = next((addr for addr, dev in interfaces.items() if dev.startswith('wl')), None)
        if not ip:
            sys.exit('未找到 Wi-Fi，请指定局域网 IPv4 地址')
        if not any(ipaddress.ip_address(ip) in ipaddress.ip_network(net) for net in ("10.0.0.0/8","172.16.0.0/12","192.168.0.0/16")):
            sys.exit('请指定局域网 IPv4 地址')
    sender = '/' + secrets.token_hex(16)
    if '--test' in sys.argv:
        viewer = '/test'
    else:
        saved = Path(__file__).resolve().with_name('.viewer')
        if not saved.exists():
            with saved.open('x') as f:
                f.write(str(secrets.randbelow(90000000)+10000000))
        code = saved.read_text().strip()
        if not re.fullmatch('[0-9]{8}', code):
            sys.exit('请检查项目中的 .viewer 文件，应为八位数字')
        viewer = '/' + code
    with ThreadingHTTPServer((ip,8765),Cast,bind_and_activate=False) as display, ThreadingHTTPServer(('127.0.0.1',0),Cast) as control:
        display.socket.setsockopt(socket.SOL_SOCKET, socket.SO_BINDTODEVICE, interfaces[ip].encode())
        display.server_bind()
        display.server_activate()
        address = 'http://' + ip + ':8765' + viewer
        host = socket.gethostname().split('.')[0]
        bookmark = 'http://' + host + '.local:8765' + viewer if re.fullmatch('[a-zA-Z0-9-]+',host) else address
        origin = 'http://127.0.0.1:' + str(control.server_port)
        print('在大屏浏览器打开',address,'，按 Ctrl+C 关闭服务。',flush=True)
        threading.Thread(target=display.serve_forever,daemon=True).start()
        if '--test' in sys.argv:
            print(origin+sender,flush=True)
        else:
            subprocess.Popen(['chromium','--new-window',origin+sender],stderr=subprocess.DEVNULL)
        try:
            control.serve_forever()
        except KeyboardInterrupt:
            display.shutdown()
