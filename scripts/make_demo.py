import json, sys
from pathlib import Path
root=Path(__file__).resolve().parents[1]
sample=[
(0, ['検証','Testing','测试'], ['MH4-D リコイル検証','MH4-D recoil test','MH4-D 后坐力测试'], ['7-7リニアでの使用感を確認','Testing with 7–7 Linear sensitivity','使用 7–7 线性灵敏度进行测试'],18),
(1, ['比較','Comparison','对比'], ['ジョイスティックの個体差比較','Joystick unit-to-unit variation comparison','摇杆个体差异对比'], ['JS13 Pro+ │ MIDAS','JS13 Pro+ │ MIDAS','JS13 Pro+ │ MIDAS'],24),
(1, ['開発','Development','开发'], ['StickOverlayの機能追加','New StickOverlay features','StickOverlay 功能更新'], ['入力カーブエディター','Input curve editor','输入曲线编辑器'],12),
(1, ['検証','Testing','测试'], ['付属USBケーブルの抵抗測定','USB cable resistance test','附带 USB 线缆电阻测试'], ['','',''],5),
(2, ['工作','DIY Projects','手工制作'], ['DS4 Type-C化用の治具','DS4 USB-C conversion jig','DS4 USB-C 改装夹具'], ['','',''],9),
(3, ['比較','Comparison','对比'], ['4bit │ 12bit 比較','4-bit │ 12-bit comparison','4 位 │ 12 位对比'], ['','',''],6),
]
states=[['進行中','In progress','进行中'],['予定','Planned','待办'],['保留','On hold','暂缓'],['完了','Completed','已完成']]
fixture={}
for i,l in enumerate(['jp','en','cn']):
 fixture[l]={'tasks':[{'id':f'00000000-0000-4000-8000-{j+1:012d}','rank':rank,'status':states[rank][i],'category':cat[i],'title':title[i],'notes':note[i],'links':[],'demoLikes':likes} for j,(rank,cat,title,note,likes) in enumerate(sample)],'updatedAt':'','partial':False}
html=(root/'site/index.html').read_text()
html=html.replace('const CONFIG={demo:false','const CONFIG={demo:true').replace('const FIXTURES=null;','const FIXTURES='+json.dumps(fixture,ensure_ascii=False).replace('</','<\\/')+';')
Path(sys.argv[1] if len(sys.argv)>1 else 'NINJIN_LAB_v2_TEST.html').write_text(html,encoding='utf-8')
