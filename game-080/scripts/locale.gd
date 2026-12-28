extends RefCounted
# Keep numeric values, bindings and user-selected units in the layout.
const TERMS="""爆破弹|Shell|砲弾
零距炮|Breach|零距離砲
钢铁咆哮|STEEL ROAR|鋼鉄の咆哮
影月|Kage|影月
港湾突入|HARBOR|港湾突入
机体整备|HANGAR|機体整備
标准型|Standard|標準型
单机关枪|MG|MG
突击型|Assault|突撃型
双轻型机关枪|Twin MG|二連MG
重装型|Heavy|重装型
中距离散弹枪|Shotgun|ショットガン
格斗|Blade|格闘
盾反|Guard|防御
推进|Boost|加速
导弹|MSL|ミサイル
母舰|Fleet|母艦
射击|Fire|射撃
四连|Chain|四連
反弹|Parry|反射
加速|Dash|加速
蓄力|Charge|溜め
支援|Strike|支援
按住|Hold|長押し
后空翻|Flip|宙返り
追踢|Kick|追撃
盾撞|Bash|盾突撃
再按|Again|再入力
突进|Rush|突進
港湾作战系统|HARBOR|港湾作戦
整备中|Loading|準備中
机兵|Mech|機兵
装甲车|Tank|戦車
战机|Jet|戦闘機
装甲|Armor|装甲
机动|Speed|機動
齐射威力|Salvo|斉射
单发火力|Power|火力
秒|s|秒
冷却|CD|冷却
僚机|Wing|僚機
切换|Swap|変更
港湾速战|Skirmish|港湾速戦
演示|Demo|デモ
九弹扇射|9 pellets|散弾9発
中距离覆盖多机|Mid-range spread|中距離制圧
双枪分锁最近两机|Dual lock|二機ロック
单敌集火|Focus on last|単体集中
单枪连射|Single MG|単発連射
中等射速与威力|Balanced|標準火力
实战教学|Training|訓練
新兵教学|Training|初級訓練
作战手册|Manual|操作説明
战役记录|Records|戦績
战役|Ops|作戦
状态加点|Upgrade|強化
战役出击|Deploy|出撃
确认|OK|決定
切换机体|Frame|機体変更
拖动旋转|Drag to rotate|ドラッグ回転
点击切换机体|Tap frame|機体変更
首领击破|Boss down|ボス撃破
精英击破|Ace down|エース撃破
暂停|Pause|停止
训练|Drill|訓練
港湾|Port|港湾
清扫|Clear|制圧
击破|KOs|撃破
背击|Rear|背撃
超频|Overdrive|加速中
连击|Hits|連撃
冲撞预警|RAM|突進警報
接管并重开|Take over|再出撃
返回整备|Hangar|格納庫
移动|Move|移動
全境通关|All clear|全域制圧
区域肃清|Clear|制圧
港湾守住了|Secure|防衛成功
机体损毁|Destroyed|機体大破
在场|Hostiles|敵数
导弹自动蓄满发射|Auto launch|自動発射
盾反使剩余冷却减半|Parry halves cooldowns|反射で冷却半減
冲刺按格斗盾撞，再按追踢，踢中再按后空翻|Boost + Blade > Bash > Kick > Flip|加速中に格闘で盾突撃、追撃、宙返り
音乐|BGM|音楽
音效|FX|効果
继续|Resume|再開
再次出击|Replay|再出撃
重新出击|Retry|やり直す
操作与辅助|Assists|操作補助
手柄与屏幕|Gamepad|パッド設定
开|On|有
关|Off|無
部件|Pts|部品
积分|Score|得点
重返|Back|復帰
点|P|点
装|E|装
战役航线|Campaign|作戦
第|#|第
周目|Run|周目
台||機
累计|Total|累計
分|pts|点
难度|Level|難度
速度|Speed|速度
攻击|ATK|攻撃
防御|DEF|防御
剩余|Left|残り
无法写入存档|Save failed|保存失敗
全部退回|Refund|全返却
按|Press|押す
跳过|Skip|スキップ
轻触屏幕跳过|Tap to skip|タップでスキップ
训练完成|Qualified|訓練完了
作战胜利|Victory|勝利
用时|Time|時間
本关积分|Score|得点
获得点数|Points|獲得点
通关奖励已计入|Bonus included|報酬加算済
可分配|Available|残り
下一周目|Next run|次の周回
下一关|Next|次の戦場
剩余装甲|Armor|残り装甲
命中|Hits|命中
次||回
区||区
格斗命中|Melee|格闘命中
段||段
继续战役|Continue|続行
存档写入失败|Save failed|保存失敗
利用掩体挡弹，推进避开重炮红圈|Use cover and boost out of red zones|遮蔽物を使い赤い円から離脱
重力翻转|Sensor|自動回転
固定横屏|Fixed|横固定
反向横屏|Reverse|逆向き
未检测到手柄|No pad|未接続
手柄已连接|Connected|接続済み
屏幕|Display|画面
左摇杆|Left stick|左スティック
十字键|D-pad|十字キー
移动与选择|Move/select|移動と決定
右摇杆|Right stick|右スティック
方向锁定|Aim|照準
按下新键|Press button|キー入力
按下想用的按键，重复键自动互换|Press a button. Conflicts swap.|キーを押すと重複時に交換
取消|Cancel|取消
选中动作后按|Press|決定後
改键，重复键自动互换|to remap. Conflicts swap.|で変更、重複時に交換
返回|Back|戻る
设置保存失败|Could not save|設定保存失敗
机库|Hangar|格納庫
右摇杆旋转|Right stick rotates|右スティック回転
打开设置|Settings|設定
恢复默认键位|Reset bindings|初期配置
取消改键|Cancel|取消
自动|Auto|自動
半自动|Hybrid|半自動
手动|Manual|手動
关闭|Off|無効
开启|On|有効
减弱|Reduced|弱
标准|Normal|標準
始终显示|Always|常時表示
隐藏|Hide|非表示
简体中文|简体中文|简体中文
日本語|日本語|日本語
敌机|Foes|敵
首领在场|BOSS|ボス
首领接近|Incoming|接近中
首领待命|Standby|待機中
换锁|Cycle|変更
锁定|Lock|固定
跳过这一步|Skip|スキップ
战术地图|Map|戦術地図
清扫区|Sectors|制圧区
本机|Player|自機
环标首领|Boss ring|円はボス
精英|Ace|エース
补给|Loot|補給
返回战场|Resume|再開
左摇杆移动 3 米，观察雷达上的青色箭头|Move 3 m. Follow the cyan arrow.|左スティックで3m移動。青い矢印が自機
移动时按住推进，尝试快速变向|Hold boost while moving.|移動中に加速を長押し
按射击，命中红色靶机|Fire and hit the red target.|射撃で赤い標的に命中
按导弹，等蓄力完成后命中|Tap missiles and wait for a hit.|ミサイルを押して命中を待つ
迎弹按盾反，让弹丸反射回去|Guard just before the shot hits.|着弾直前に防御して反射
靠近靶机按格斗，命中任意一段|Move close and land a blade hit.|近づいて格闘を当てる
按母舰，用支援导弹命中靶机|Call the fleet and land a strike.|母艦の支援で命中させる
实战|Combat|実戦
击破靶机完成训练，试试绕背攻击|Destroy the target. Try a rear shot.|背後から攻撃して撃破
瞄准方式|Aim mode|照準
自动射击|Auto fire|自動射撃
画面震动|Shake|画面振動
触屏按键|Touch HUD|タッチ
作战提示|Hints|ヒント
语言|Language|言語
手柄|Pad|パッド
上一页|Previous|前へ
下一页|Next|次へ
存档|Slot|記録
最高分|Best|最高点
累计作战|Time|時間
两份战役记录独立保存。切换后可以随时回来继续。|Both slots keep separate saves. Switch back anytime.|記録は別々に保存。いつでも切替可能。
继续另一战役|Load campaign|別の記録
开始新战役|New campaign|新規作戦
已自动保存|Saved|保存済
保存失败|Save failed|保存失敗
自动跟踪，右摇杆关闭|Auto tracking|自動追尾
推右杆瞄准，松开后恢复跟踪|Release stick for auto aim|離すと自動追尾
松开右杆后保持方向|Release to hold aim|離しても方向維持
或|or|または
雷达|Map|地図
恢复辅助与声音默认值|Reset assists and audio|補助と音声を初期化
分区清扫|Sweep|制圧
首领最后入场|Boss last|最後にボス
注意雷达警标|Check radar|地図確認
首领|Boss|ボス
精英接战|Ace|エース戦
僚机撤离|Wing out|僚機離脱
僚机归队|Wing back|僚機復帰
突袭指挥车|Raider|襲撃車
要塞重坦|Fortress|要塞戦車
赤潮重装|Red tide|赤潮
修理包|Repair|修理
强化部件|Part|部品
盾反成功|Parry|反射
剩余冷却|CD|冷却
附近无目标|No target|敵なし
支援保留|Held|温存
母舰支援|Fleet|艦隊
覆盖射击|Barrage|弾幕
僚机离线|Wing lost|僚機離脱
秒后重返|s to repair|秒後復帰
重炮预警|Artillery|砲撃
离开红圈|Evade|回避
沙漠哨站|Dunes|砂漠
林地圣域|Sanctuary|聖域
雨巷孤城|Rain City|雨の街
工业废墟|Iron Grave|工場跡
雪原突围|Whiteout|雪原
夜幕要塞|Nightfall|夜の要塞
终焉战场|Ember|終戦
沙地行驶会扬尘 · 岩石可作掩护|Use rocks for cover in the dust.|砂塵の中で岩を盾にする
林地游击 · 敌军皮卡部队来袭|Watch for raiders among the trees.|森に潜む車両に注意
暴雨+闪电 · 浅水区减速|Storms and slow water.|雷雨と浅瀬に注意
油污地面大幅减速 · 废墟掩体多|Use cover and avoid oil.|油で減速、遮蔽物を活用
冰面减速 · 河道横穿战场|Cross the frozen river carefully.|凍った川で減速
夜雨闪电 · 能量地板减速|Storms and energy floors.|雷雨と減速床
新兵|Rookie|新兵
熟练|Regular|一般
老兵|Veteran|古参
王牌|Elite|達人
装甲加点随难度调整|HP per point varies by difficulty|難度で装甲強化値が変化
每四关获装甲板|Plate every 4 stages|4ステージ毎に装甲板
装甲板|Plates|装甲板
高速履带|Tracks|履帯
火控芯片|FCS|火器管制
复合装甲|Composite|複合装甲
僚机火力|W. ATK|僚機攻撃
僚机装甲|W. HP|僚機装甲
僚机射速|W. Rate|僚機連射
拦截范围|Intercept|迎撃
自适应|Flex|自動
护航|Guard|護衛
突击|Rush|突撃
单机|Solo|単独
空格|Space|空白
奖励|Bonus|報酬
抢占两座雷达塔，抵达北侧撤离点|Capture both radars. Exit north.|レーダーを2基確保し北へ脱出
进入金环停留，两个雷达站可任选先后|Stay in each ring, in either order.|どちらの円からでも占領できる
击破赶来增援的首领|Defeat the incoming boss|増援ボスを撃破
任选两处救生舱，带幸存者返回营地|Bring two pods back to camp.|救命ポッドを2個以上持ち帰る
靠近救生舱自动接驳，第三舱可绕行|Collect by proximity. A third is optional.|接近で救助。3個目は任意
三组幸存者全部带回|Rescue all three crews|3組全員を救助
取回数据核，避开火力送入上行站|Carry the data core to the uplink.|データを通信局まで運ぶ
携带时受伤会掉电。电量耗尽须回去重取|Hits drain power. Reload at zero.|被弾で消耗。ゼロになったら再取得
数据完整度至少 75%|Deliver at 75% integrity or higher|データを75%以上残す
保护发电机，驱离接近核心的敌人|Protect the generator for 18 s.|発電機を18秒間守る
守在核心附近恢复稳定度，敌机进入会干扰|Stay close to repair. Keep foes outside.|近くで修理し敵を円の外へ
稳定度保持在 75% 以上|Keep stability above or at 75%|安定度を75%以上に保つ
护送雪地车穿过冰河，靠近可抢修|Guide the snowcat over the river.|雪上車を護衛して川を渡る
跟车前进，驶离过远时雪地车停车等待|Stay near to repair. Too far and it stops.|近くで修理。離れると停止
雪地车装甲至少 80%|Finish with 80% hull or better|車両装甲を80%以上残す
绕开两站的扫描扇区，随后撤离|Hack two jammers and escape.|電波塔を2基解除して脱出
环内自由交战，绕开旋转的红色扫描扇区|Fight in the ring. Avoid the red scan.|赤い走査範囲を避けながら戦闘
全程不触发扫描警报|Avoid both scanners|警報を発生させない
熔心裂谷|Last Ember|火口
限时关闭三处泄压阀，击破守卫首领|Seal three vents. Defeat the boss.|バルブを3個閉じてボスを倒す
第一阀打开后开始倒计时，提前规划路线|The first valve starts a 56 s timer.|最初のバルブで56秒の計時開始
开阀后 30 秒内完成泄压|Seal the vents within 30 s|30秒以内に3個閉じる
浮港天车|Skyhook|空中港
追上两只移动吊钩，释放货箱送上船|Match both hooks. Deliver to port.|両方のフックと同期して港へ運ぶ
进入吊钩下方保持同步，最后到码头交货|Follow each moving hook until linked.|フックの下を移動して同期
吊钩同步不中断|Never lose sync with either hook|一度も同期を切らさない
风暴之眼|Slipstream|台風の目
推进穿越四道风门，赶在风暴前冲线|Boost through four gates. Finish.|4門を加速で抜けゴールへ
顶住侧风推进穿门，击毁风闸中继车加时|Boost across the wind. Destroy the relay for +5s.|横風の中を加速し、中継車を破壊して5秒延長
首道风门后 22 秒冲线|Finish within 22 s of gate one|最初の門から22秒以内に到着
逐潮森湾|Tide Runner|潮の森
分两趟救援，沿河追上移动接驳船|Shuttle two teams to the ferry.|救助隊を2回に分けて船へ運ぶ
一次载一组，金色航标会沿水道往返|One team per trip. Follow the ferry.|1組ずつ移動する船へ
40 秒内转运两队|Save both teams within 40 s|40秒以内に2組救出
借雷之城|Thunder|雷の街
赶到落雷圈蓄电三次，盾反也可引雷|Catch three strikes or parry shots.|落雷か反射で3回充電
读秒归零时站在电圈中，或用盾反提前充电|Be inside at zero. Parry to charge early.|時間切れに円内に立つ。反射なら即充電
用盾反引雷至少一次|Charge by parrying at least once|反射で1回以上充電
白镜冰湖|Mirror Ice|白い鏡
击破三台镜卫，回收碎片重启灯塔|Recover three shards. Relight.|鏡の破片を3個集めて灯台を再起動
金标是镜卫，击破后靠近紫色碎片回收|Gold guards drop violet shards.|金の敵を倒して紫の破片に接近
回收镜片后击破首领|Defeat the boss after collecting|回収後にボスを撃破
暗夜截击|Blackout|夜間迎撃
截停两辆运载车，回收密钥后撤离|Stop two couriers. Extract both keys.|輸送車を2台止めて鍵を持ち帰る
重击破盾或削减一半装甲，靠近回收密钥|Break the guard or halve HP. Collect the keys.|重撃または装甲半減で鍵を回収
至少逼停一辆运载车|Stop one truck without destroying it|1台以上を撃破せず停止
天穹升降台|Sky Lift|空中リフト
登上移动升降台，随台前进完成升空|Ride the moving lift to ascend.|移動リフトに乗って上昇
跟随平台积累高度，离开平台高度会回落|Stay on it for 14 s. Leaving loses height.|14秒間乗る。離れると高度が下がる
连续乘台 9 秒|Ride continuously for 9 s|9秒連続で乗る
时间折痕|Afterimage|時間の折目
留下时间残影，同时压住两块踏板|Let your echo hold the other pad.|残像と同時に両側の床を踏む
录入后同步，第二组须重击打断或摧毁核心|Strike or destroy the second jammer. Then sync.|第2組は妨害装置を強打または破壊し同期
两次残影都一次成功|Both pairs on the first try|2組とも一度で成功
日蚀之门|Eclipse|日食の門
点亮双塔，击破指挥官，穿过日蚀之门|Light two towers. Beat the boss. Escape.|双塔を起動し司令官を倒して門へ
首领击破后还有最后一次限时撤离|The gate closes 43 s after the boss falls.|撃破後43秒で門が閉じる
终战中发动一次追击|Order a pursuit in the finale|最終戦で追撃を指示
选关演习|Rehearsal|作戦演習
开始演习|Launch sim|演習開始
演习完成|Sim clear|演習成功
返回选关演习|Back to rehearsal|演習一覧へ
演习结束|Sim complete|演習終了
演习沿用当前配装，不结算奖励，不改战役进度|Use your loadout. No rewards or campaign progress.|今の装備で演習。進行と報酬は記録しません
战役进度保持不变|Campaign unchanged|進行に影響なし
战功|Bonus|戦功
战功达成|Bonus earned|戦功達成
额外|Extra|追加
战功未达成|Bonus missed|戦功未達
任务完成|Mission clear|作戦完了
目标导航|Objective|目標
点圆环指定目标|Tap ring to pin|円で目標指定
选择目标|Pin objective|目標指定
改换导航|Cycle objective|目標変更
已错过|Missed|未達
已满足|Secured|達成
金环|Gold|金の円
任务目标|Objective|作戦目標
领队|Leader|隊長
破阵|Break|妨害
追击|Pursuit|追撃
双机追击|Pincer|共同追撃
单机追击|Salvo|単機追撃
击中领队打断夹击|Hit the leader to break their attack|隊長に命中させて妨害
盾反破阵|Parried|反射成功
蓄力打断|Interrupted|中断成功
追击就绪|Pursuit ready|追撃可能
侧翼包抄|Flanking|側面攻撃
追加齐射|Extra salvo|追加発射
上传数据核|Upload|送信
任务优先|Focus mission|任務優先
倒计时内压住对侧|Reach the other pad before time runs out|時間内に対岸の床へ
避开红色扇区   /   环内可交战|Dodge the scanner. Fire at will.|走査を避けて攻撃
入侵|Intruders|侵入
全部接驳|All aboard|救助完了
关闭泄压阀|Seal vents|バルブ閉鎖
冲过终点|Finish|ゴール
前往同步端|Next pad|次の床へ
北侧撤离点开放|North exit open|北の出口が開放
升降台|Lift|リフト
占领雷达|Take radars|占領
发电机|Generator|発電機
发电机失守|Generator lost|発電機破壊
受干扰|Contested|妨害中
可绕行|Bypass|回避可能
吊钩|Hook|フック
同步升空|Ascend|上昇
同步吊钩|Link hooks|フック同期
同步端|Sync|同期
启动发电机|Start generator|発電開始
回收密钥|Get keys|鍵回収
回收镜片|Get shards|破片回収
增援|Inbound|増援
守住发电机|Defend|防衛
完整度|Integrity|残量
密钥|Key|鍵
密钥运载车逃离|Courier escaped|輸送車が離脱
封印塔|Seal|封印塔
干扰站|Jammer|妨害塔
干扰解除|Jammers off|妨害解除
平台正在上升|Lift rising|リフト上昇中
引雷圈|Charge|充電
蓄电完成|Fully charged|充電完了
追击可引落终雷|Pursue for a final bolt|追撃で最後の雷を落とす
双机包抄|Pincer|挟撃
胜利已锁定|Win secured|勝利確定
交叉火力|Crossfire|交差射撃
终雷命中|Bolt hit|雷撃命中
章节奖励|Chapter bonus|章報酬
引雷蓄电|Catch bolts|落雷充電
录入残影|Record|記録
待救小队|Team|救助隊
截获密钥|Intercept|鍵を確保
护送|Escort|護送
接回小队|Pick up|救助
接驳船|Ferry|船
推进穿门|Boost gates|加速通過
携密钥撤离|Extract|鍵を持ち脱出
撤离|Exit|出口
救援接驳|Rescue|救助
救生舱|Pod|ポッド
数据损坏|Data lost|データ消失
数据核|Core|コア
数据装载|Loaded|装着
日蚀之门关闭|Gate closed|門が閉鎖
残影|Echo|残像
残影双踏板|Echo pads|残像同期
残影就位|Echo set|残像設置
残影消散|Echo faded|残像消失
点亮双塔|Power up|塔を起動
熔心过载|Core overload|炉心過熱
电容充能|Charging|充電中
留在圈内等落雷|Hold position until lightning strikes|円内で落雷を待つ
登船转运|To ferry|乗船
盾反引雷|Bolt parry|反射充電
移动时按住推进|Hold boost as you move|動きながら加速
稳定|Stability|安定
穿越日蚀之门|Escape|門を抜ける
维修中|Repairing|修理中
装船放行|Deliver|積み込み
读取数据核|Load core|コア取得
跟车护送|Escort|護送
车体|Hull|車両
转移到下一圈|Next ring|次の円へ
运载车|Truck|輸送車
运载车迫停|Stopped|停止
返回营地|To camp|帰還
进圈或盾反引雷|Stand in the ring or parry a shot|円に入るか反射
进度减慢|Slower|減速
追上升降台|Catch the lift|リフトを追う
送回营地|Camp|帰還
通道打开|Gate open|開門
避开火力|Dodge fire|被弾注意
重启灯塔|Relight|再点灯
重新录入|Record again|再記録
重新读取|Reload|再取得
错过落雷|Missed|失敗
镜卫|Sentinel|番兵
镜片|Shard|破片
阀门|Valve|バルブ
阻截首领|Stop boss|ボスを倒す
限时撤离|Escape now|脱出せよ
雪地车损毁|Snowcat lost|雪上車破壊
绕开扫描|Hack|潜入
靠近雪地车|Stay near the snowcat|雪上車に接近
额外救援|Extra pod|追加救助
风暴封锁|Storm closed in|嵐に突入
风门|Gate|風門
首领将至|Boss incoming|ボス接近
首领拦截|Boss alert|ボス出現"""
var words={}
var pattern=RegEx.new()
var memo=[{},{},{}]
func _init():
 pattern.compile("[一-"+String.chr(40959)+"]+")
 for row in TERMS.split("\n"):
  var cols=row.split("|")
  words[cols[0]]=cols
func localize(text,lang):
 if lang==0 or text.is_empty():return text
 var cache=memo[lang]
 if cache.has(text):return cache[text]
 var value=text.replace("钢 铁 咆 哮","钢铁咆哮").replace("影 月","影月").replace("港 湾 突 入","港湾突入").replace("机 体 整 备","机体整备")
 if words.has(value):return words[value][lang]
 var offset=0
 var out=""
 for m in pattern.search_all(value):
  var s=m.get_string()
  out+=value.substr(offset,m.get_start()-offset)+(words[s][lang] if words.has(s) else s)
  offset=m.get_end()
 out+=value.substr(offset)
 if cache.size()>800:cache.clear()
 cache[text]=out
 return out

const EN=[
 ["Movement & radar","Move with WASD or the left stick. Boost costs energy.","Red dots are enemies, gold diamonds are aces and white squares are supplies.","Tap the radar or press Tab / L3 to open the map."],
 ["Aiming","Hold Fire. Lock with I or R3. Guard + Fire or C launches a shell.","Hybrid returns to auto after 0.65 s. Manual holds your heading.","Aim with arrows or the right stick. Missiles track independently."],
 ["Frames","SD uses a single MG and runs under boost.","S fires twin guns at two targets and flies under boost.","H glides on tracks and fires nine pellets at close to medium range."],
 ["Missiles","Tap once with a nearby target to charge and launch.","SD / S / H fire 6 / 4 / 10 missiles respectively.","Missiles split across targets and can reacquire."],
 ["Fleet","The carrier prioritizes your lock, then nearby enemies.","No target costs no cooldown. A launched strike waits up to 8 s.","Use the high arc to attack over cover."],
 ["Impact","Ram and immediately fire for a point-blank blast.","Use blade during boost to bash. Press again to kick.","After the kick lands, press again to flip. You can fire midair."],
 ["Guard","Guard just before impact to return a projectile.","A parry halves remaining skill cooldowns.","Blades erase shots. Boost out of red artillery zones."],
 ["Melee","Draw cut, sweep, thrust and kick form one attack.","Cancel into guns, missiles or boost at any stage.","Press blade again after a kick connects to flip."],
 ["Terrain","Watch for dust and thunderstorms.","Water, oil, ice, energy floors and lava slow movement.","Cover blocks direct fire. Flank to hit rear armor."],
 ["Loot","Repairs restore 16 HP. Parts pay for upgrades.","Gear automatically improves armor, mobility, attack or defense.","Ram kills, parries and combos improve drop rates."],
 ["Campaign","Hold + or - to adjust the nine shared upgrades.","Defeat restores your pre-battle save. Gear and score carry over.","Clear all 16 missions to refund spent points for the next run."],
 ["Wing","Pick SD, H, S or another escort in the hangar.","Tap Wing or press Q / BACK for Vanguard, Cover or Auto.","Escorts leave ace duels. Repair takes 8 seconds."],
 ["Combos","Rear shots deal 1.5x damage.","Hits count your strikes. They expire after 5 s in missions.","Missiles and parries give bonus points. 60 points boost speed and fire rate."],
 ["Objectives & extraction","Tap radar, then a ring to pin. V / X cycles targets.","Clear both the task and the boss in missions 07 and 16. Other bosses are optional.","Each bonus challenge awards one part on a campaign victory."],
 ["Break & pursue","Gold chevrons mark the leader. Hit during windup or parry a shot.","Tap Pursuit or press F / BACK within 3.2 s. The wing flanks your target.","Alone you fire two missiles. Your regular launcher stays ready."],
 ["Mission rehearsal","Open Campaign, then Rehearsal (V / Y). Choose any of the 16 missions.","Choose with the pad or arrows. Start with A or Enter. Go back with B or Esc.","Try your loadout without changing progress, upgrades or scores."],
 ["Material credits","NVIDIA SimReady Assets     /     CC BY 4.0     /     Adapted material maps","huggingface.co/datasets/nvidia/simready-assets","creativecommons.org/licenses/by/4.0/     •     Full credit in assets/credits.txt"]]
const JA=[
 ["移動と地図","左スティックかWASDで移動。加速でエネルギーを消費。","赤は敵、黄色はエース、白は補給。","地図をタップ、またはTab / L3で大きく表示。"],
 ["照準","長押しで連射。IかR3で目標変更。防御と射撃またはCで砲弾。","半自動は0.65秒後に自動復帰。手動は方向維持。","右スティックか矢印で照準。ミサイルは独立追尾。"],
 ["機体","SDはMGを装備し、加速で疾走。","Sは二機を同時に狙い、加速で飛行。","Hは履帯で移動。近中距離で散弾を9発発射。"],
 ["ミサイル","近くの敵を捕捉して一度押すと自動発射。","SD / S / Hはそれぞれ6 / 4 / 10発。","複数の敵を狙い、目標を失うと再追尾。"],
 ["母艦支援","固定した敵から順に周囲を攻撃。","敵がいない時は温存。発射待機は最大8秒。","遮蔽物の向こうを上空から攻撃。"],
 ["突撃","衝突直後に射撃で零距離砲。","加速中に格闘で盾突撃。再入力で追撃。","命中後に再入力で宙返り。空中射撃も可能。"],
 ["防御","着弾直前に防御すると反射。","成功すると残りの冷却時間が半減。","剣で敵弾を消せる。赤い円からは離脱。"],
 ["格闘","袈裟斬り、横斬り、突き、蹴りの四連撃。","各段を射撃、ミサイル、加速で中断可能。","蹴りの命中後に格闘で宙返り。"],
 ["地形","砂漠の砂塵と夜の雷雨に注意。","水面、油、氷、特殊床、溶岩で減速。","遮蔽物で弾を防ぎ、背後を狙う。"],
 ["補給","修理で装甲が16回復。部品で強化。","装備で装甲、速度、攻撃、防御が上昇。","突撃、反射、連撃で報酬が増加。"],
 ["強化と周回","自機と僚機で部品共有。長押しで連続変更。","失敗すると出撃前に復帰。装備と得点は次の周回へ。","全16戦を終えると強化点を全返却。"],
 ["僚機","格納庫で僚機を変更。影月 SD / H / S も可能。","僚機ボタンか Q / BACK で先鋒、護衛、自動に変更。","損傷時は8秒で復帰。エース戦では一時離脱。"],
 ["連撃","背後からの命中で威力1.5倍。","Hits は自機の命中数。作戦中は5秒で終了。","ミサイルと反射に加点。60点で移動・連射が加速。"],
 ["任務と脱出","地図の円で目標を指定。V / X で切替。","第7戦と第16戦ではボス撃破も必要。他のボスは回避可能。","戦功を達成して勝利すると部品を1個追加。"],
 ["妨害と追撃","金の二重線が隊長。攻撃準備を妨害するか敵弾を反射。","3.2秒以内に追撃ボタンか F / BACK で僚機が側面を攻撃。","単独時は2発発射。通常ミサイルの冷却はそのまま。"],
 ["作戦演習","出撃準備の演習ボタンか V / Y で全16戦から選べる。","方向キーで選び、A / Enter で開始、B / Esc で戻る。","今の装備で挑戦。進行・得点・装備は変化しない。"],
 ["素材情報","NVIDIA SimReady Assets    /    CC BY 4.0    /    材質を調整して使用","huggingface.co/datasets/nvidia/simready-assets","creativecommons.org/licenses/by/4.0/     •     assets/credits.txt"]]

