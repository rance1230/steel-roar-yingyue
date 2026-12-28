extends RefCounted
# Existing local balance tables with a separate 16-operation route sheet.
const Routes=preload("res://scripts/routes.gd")
const LEVELS=[
 {
  "th": 0,
  "ground": "dry",
  "rain": false,
  "river": false,
  "quota": 20,
  "tankR": 0.5,
  "hp": 1,
  "rate": 1,
  "dmg": 1,
  "conc": 4,
  "boss": "tank",
  "bossHp": 380
 },
 {
  "th": 1,
  "ground": "grass",
  "rain": false,
  "river": false,
  "quota": 22,
  "tankR": 0.5,
  "hp": 1.1,
  "rate": 1.05,
  "dmg": 1,
  "conc": 5,
  "boss": "truck",
  "bossHp": 470
 },
 {
  "th": 2,
  "ground": "grass",
  "rain": true,
  "river": true,
  "quota": 24,
  "tankR": 0.55,
  "hp": 1.2,
  "rate": 1.15,
  "dmg": 1.1,
  "conc": 5,
  "boss": "tank",
  "bossHp": 555
 },
 {
  "th": 3,
  "ground": "waste",
  "rain": false,
  "river": false,
  "quota": 26,
  "tankR": 0.5,
  "hp": 1.3,
  "rate": 1.2,
  "dmg": 1.15,
  "conc": 6,
  "boss": "truck",
  "bossHp": 645
 },
 {
  "th": 4,
  "ground": "dry",
  "rain": false,
  "river": true,
  "quota": 28,
  "tankR": 0.6,
  "hp": 1.4,
  "rate": 1.3,
  "dmg": 1.2,
  "conc": 6,
  "boss": "tank",
  "bossHp": 730
 },
 {
  "th": 5,
  "ground": "waste",
  "rain": true,
  "river": false,
  "quota": 29,
  "tankR": 0.6,
  "hp": 1.5,
  "rate": 1.4,
  "dmg": 1.25,
  "conc": 7,
  "boss": "truck",
  "bossHp": 820
 },
 {
  "th": 6,
  "ground": "waste",
  "rain": false,
  "river": true,
  "quota": 30,
  "tankR": 0.65,
  "hp": 1.6,
  "rate": 1.5,
  "dmg": 1.3,
  "conc": 8,
  "boss": "tank",
  "bossHp": 1085
 },
 {"th":3,"ground":"waste","rain":false,"river":false,"quota":24,"tankR":0.5,"hp":1.37,"rate":1.2,"dmg":1.13,"conc":6,"boss":"truck","bossHp":660},
 {"th":0,"ground":"dry","rain":false,"river":false,"quota":23,"tankR":0.5,"hp":1.32,"rate":1.18,"dmg":1.07,"conc":4,"boss":"tank","bossHp":660},
 {"th":1,"ground":"grass","rain":false,"river":true,"quota":26,"tankR":0.5,"hp":1.41,"rate":1.23,"dmg":1.12,"conc":5,"boss":"truck","bossHp":705},
 {"th":2,"ground":"grass","rain":true,"river":true,"quota":27,"tankR":0.55,"hp":1.45,"rate":1.25,"dmg":1.14,"conc":5,"boss":"tank","bossHp":760},
 {"th":4,"ground":"dry","rain":false,"river":true,"quota":28,"tankR":0.6,"hp":1.48,"rate":1.28,"dmg":1.15,"conc":6,"boss":"tank","bossHp":800},
 {"th":5,"ground":"waste","rain":true,"river":false,"quota":27,"tankR":0.6,"hp":1.43,"rate":1.24,"dmg":1.15,"conc":7,"boss":"truck","bossHp":745},
 {"th":5,"ground":"waste","rain":true,"river":false,"quota":26,"tankR":0.6,"hp":1.46,"rate":1.27,"dmg":1.16,"conc":7,"boss":"tank","bossHp":820},
 {"th":4,"ground":"dry","rain":false,"river":true,"quota":27,"tankR":0.65,"hp":1.5,"rate":1.3,"dmg":1.2,"conc":8,"boss":"truck","bossHp":935},
 {"th":6,"ground":"waste","rain":false,"river":true,"quota":30,"tankR":0.65,"hp":1.61,"rate":1.4,"dmg":1.25,"conc":8,"boss":"tank","bossHp":1150}
]
const HULLS={
 "assault": {
  "i18n": "hullA",
  "hp": 0.92,
  "taken": 1.05,
  "spd": 1.1,
  "cannon": 1.05,
  "blast": 1,
  "mgDps": 1.1,
  "breach": 1.25,
  "move": {
   "mass": 0.8,
   "accel": 1.12,
   "turnRate": 10,
   "lateralGrip": 0.78,
   "brake": 1.2,
   "sprint": 1.2
  },
  "turret": {
   "rate": 14
  },
  "missile": {
   "maxLocks": 4,
   "chargeTime": 0.24,
   "cd": 1.6,
   "blast": 1
  },
  "shield": {
   "dur": 0.3,
   "perfect": 0.11,
   "cd": 0.85
  },
  "vis": {
   "s": 0.94,
   "hull": "#c9702a",
   "hi": "#ffe0b0",
   "dk": "#7a4315",
   "trim": "#f6b94e",
   "turret": "#a85a20",
   "barrel": "#3a3f46",
   "track": "#6a4a28",
   "glow": "#f6b94e",
   "ring": "#f6b94e",
   "twin": false,
   "callsign": "STRIDER-03"
  }
 },
 "balanced": {
  "i18n": "hullB",
  "hp": 1,
  "taken": 1,
  "spd": 1,
  "cannon": 1.05,
  "blast": 1,
  "mgDps": 1,
  "breach": 1,
  "move": {
   "mass": 1,
   "accel": 1,
   "turnRate": 10,
   "lateralGrip": 1,
   "brake": 1,
   "sprint": 1
  },
  "turret": {
   "rate": 10
  },
  "missile": {
   "maxLocks": 6,
   "chargeTime": 0.9,
   "cd": 3.2,
   "blast": 1
  },
  "shield": {
   "dur": 0.45,
   "perfect": 0.14,
   "cd": 0.85
  },
  "vis": {
   "s": 1,
   "hull": null,
   "hi": null,
   "dk": null,
   "trim": null,
   "turret": null,
   "barrel": null,
   "track": null,
   "glow": null,
   "ring": null,
   "twin": false,
   "callsign": "IRONCLAD-07"
  }
 },
 "heavy": {
  "i18n": "hullC",
  "hp": 1.18,
  "taken": 0.9,
  "spd": 0.88,
  "cannon": 1.18,
  "blast": 1.2,
  "mgDps": 0.9,
  "breach": 1.1,
  "move": {
   "mass": 1.45,
   "accel": 0.88,
   "turnRate": 10,
   "lateralGrip": 1,
   "brake": 0.8,
   "sprint": 0.85
  },
  "turret": {
   "rate": 7
  },
  "missile": {
   "maxLocks": 10,
   "chargeTime": 1.8,
   "cd": 5.2,
   "blast": 1.35
  },
  "shield": {
   "dur": 1.6,
   "perfect": 0.13,
   "cd": 3.6,
   "fortress": true
  },
  "vis": {
   "s": 1.15,
   "hull": "#3d4652",
   "hi": "#c8d2da",
   "dk": "#252b33",
   "trim": "#f6b94e",
   "turret": "#2f3742",
   "barrel": "#20262e",
   "track": "#2a323c",
   "glow": "#8fd8e8",
   "ring": "#ff7a5c",
   "twin": true,
   "callsign": "BASTION-09"
  }
 }
}
const WINGS={
 "assault": {
  "i18n": "wA",
  "fire": 0.78,
  "hp": 0.7
 },
 "guard": {
  "i18n": "wG",
  "fire": 0.6,
  "hp": 0.9,
  "guard": true
 },
 "flex": {
  "i18n": "wF",
  "fire": 0.7,
  "hp": 0.8,
  "adapt": true
 }
}
const DIFFS=[
 {
  "ai": 0.7,
  "react": 0.75,
  "hp": 0.8,
  "acc": 0.7,
  "drop": 0.95,
  "reward": 1.0
 },
 {
  "ai": 0.85,
  "react": 0.9,
  "hp": 0.95,
  "acc": 0.85,
  "drop": 1.0,
  "reward": 1.15
 },
 {
  "ai": 1,
  "react": 1,
  "hp": 1.1,
  "acc": 1,
  "drop": 1.0,
  "reward": 1.35
 },
 {
  "ai": 1.15,
  "react": 1.15,
  "hp": 1.3,
  "acc": 1.15,
  "drop": 1.05,
  "reward": 1.65
 },
 {
  "ai": 1.3,
  "react": 1.3,
  "hp": 1.55,
  "acc": 1.3,
  "drop": 1.1,
  "reward": 2.1
 }
]
const lvNames=Routes.TITLES
const lvHints=Routes.HINTS
const diffNames=[
 "新兵",
 "熟练",
 "老兵",
 "精英",
 "王牌"
]
const eqNames={
 "armor": "装甲板",
 "track": "高速履带",
 "fire": "火控芯片",
 "comp": "复合装甲"
}
