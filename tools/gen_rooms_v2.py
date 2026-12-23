import json, sys
from collections import defaultdict, deque

ZM={'prologue':1.0,'jaws':1.45,'throat':1.85,'stomach':2.3,'veins':2.6,'heart':3.1,'belly':3.7}
GM={'prologue':1.0,'jaws':1.15,'throat':1.3,'stomach':1.45,'veins':1.6,'heart':1.8,'belly':2.0}
# kind: (hp, gold, flies, root_kin)
KIND={
'ROOT_PEASANT':(22,12,0,1),'VAMPIRE_BAT':(16,14,1,0),'GHOUL':(26,15,0,0),'THORN_HOUND':(28,18,0,1),
'CULTIST_ACOLYTE':(24,20,0,0),'SKELETON':(26,16,0,0),'CURSED_IMP':(28,18,0,0),'MEDUSA_HEAD':(18,18,1,0),
'TITHE_COLLECTOR':(60,28,0,0),'SPORE_GARDENER':(56,24,0,1),'BLOOD_SIPHON':(52,26,0,0),'MIRROR_PENITENT':(64,32,0,0),
'BARK_SENTRY':(30,20,0,1),'ROOT_LASHER':(24,16,0,1),'HUNTER_BEAK':(30,24,0,0),'ORDER_CROSSBOW':(22,22,0,0),
'VAT_LEECH':(28,20,0,0),'BOTTLE_WRAITH':(18,20,1,0),'PULSE_WORM':(24,20,0,0),'CLOT_BRUTE':(46,30,0,0),
'PLATELET_SWARM':(12,10,1,0),'STONE_HANDMAIDEN':(40,28,0,0),'CHOIR_WRAITH':(26,26,1,0),
'GRAFT_KNIGHT':(50,32,0,1),'SEED_EATER':(30,26,0,1),'BLOOM_TURRET':(28,22,0,1),'DISTILLER_ADEPT':(70,40,0,0),
}

class B:
    def __init__(s,rid,name,kind,W,theme,zone,units=None,**o):
        s.rid,s.name,s.kind,s.W,s.theme,s.zone,s.o=rid,name,kind,W,theme,zone,o
        s.units=units or max(1,round(W/20))
        s.ents=[];s.occ=[];s.occp=[];s.occa=[];s.plats=[];s.used=set();s.extra={}
        s.boss_id='';s.has_back=o.get('back',True);s.has_fwd=o.get('fwd',True)
        s.extra_entries={};s.extra_exits=[]
        (s.build_h if kind in('H','SEC') else s.build_v)()
    # ---------- tile building
    def build_h(s):
        W=s.W;o=s.o;g=[['.']*W for _ in range(12)];s.g=g;s.floor=10
        chaos=s.theme=='chaos'
        for c in range(W): g[10][c]=g[11][c]='#'
        if chaos:
            for c0 in range(0,W,24):
                for c in range(c0,min(c0+6,W)): g[0][c]='#'
            if o.get('left_wall'):
                for r in range(1,10): g[r][0]=g[r][1]='#'
        else:
            top=2 if o.get('ceiling',True) else 0
            if top==2:
                for c in range(W): g[0][c]=g[1][c]='#'
            for r in range(top,10):
                g[r][0]=g[r][1]='#'; g[r][W-1]=g[r][W-2]='#'
        brows=o.get('back_rows',(7,8,9)); frows=o.get('fwd_rows',(7,8,9))
        if s.has_back:
            for r in brows: g[r][0]=g[r][1]='.'
        if s.has_fwd:
            for r in frows:
                if W-1>=0: g[r][W-1]=g[r][W-2]='.'
        s.back_rect=[0,min(brows),1,len(brows)]
        s.fwd_rect=o.get('fwd_rect',[W-1,min(frows),1,len(frows)])
        dl=o.get('door_left');dr=o.get('door_right')
        if dl:
            for r in (7,8,9): g[r][5]='D'
        if dr:
            for r in (7,8,9): g[r][W-3]='D'
        s.arrive=o.get('arrive',('left',[2,o.get('arrive_y',10)]))
        s.back=('right',[W-2 if dr else W-3,10])
        if o.get('arrive_y')==6:
            s.g[6][2]=s.g[6][3]='#'
    def build_v(s):
        W,Hh=20,36;g=[['.']*W for _ in range(Hh)];s.g=g;s.floor=34;s.W=W
        for c in range(W): g[0][c]=g[1][c]=g[34][c]=g[35][c]='#'
        for r in range(2,34):
            g[r][0]=g[r][1]=g[r][18]=g[r][19]='#'
        if s.kind=='VA':
            for r in (31,32,33): g[r][0]=g[r][1]='.'
            for r in (3,4,5): g[r][18]=g[r][19]='.'
            s.arrive=('bottom_left',[2,34]);s.back=('top_right',[17,6])
            s.back_rect=[0,31,1,3];s.fwd_rect=[19,3,1,3]
            if s.o.get('secret'):
                for c in range(0,7): g[10][c]='#'
                g[8][0]=g[9][0]='.';g[8][1]=g[9][1]='S'
                s.extra_entries['secret']=[4,10]
                s.extra_exits.append({'rect':[0,8,1,2],'to':'secret','entry':'right'})
            pat=[3,9,13,8,4,10,14]
            for i,r in enumerate(range(32,5,-2)): s.plat(pat[i%7],r,4)
        else:
            for r in (7,8,9): g[r][0]=g[r][1]='.'
            for r in (31,32,33): g[r][18]=g[r][19]='.'
            for c in range(0,9): g[10][c]='#'
            s.arrive=('top_left',[2,10]);s.back=('bottom_right',[17,34])
            s.back_rect=[0,7,1,3];s.fwd_rect=[19,31,1,3]
            pat=[9,4,10,5,11,6,12,7,13,8,14]
            for i,r in enumerate(range(12,33,2)): s.plat(pat[i%11],r,4)
    def plat(s,x,row,L=4):
        if x<2 or x+L>s.W-2: return False
        if any(s.g[row][c]!='.' for c in range(x,x+L)): return False
        for c in range(x,x+L): s.g[row][c]='='
        s.plats.append((x,row,L));return True
    def mound(s,x,tw=6):
        cells=[(7,x,tw+2),(8,x-1,tw+4),(9,x-2,tw+6)]
        for r,x0,w in cells:
            if x0<2 or x0+w>s.W-2 or any(s.g[r][c]!='.' for c in range(x0,x0+w)): return False
        for r,x0,w in cells:
            for c in range(x0,x0+w): s.g[r][c]='#'
            s.g[r][x0]='/';s.g[r][x0+w-1]='\\'
        return True
    def solid(s,x,y,w,h):
        for r in range(y,y+h):
            for c in range(x,x+w): s.g[r][c]='#'
    def spikes(s,x,n):
        if all(s.g[9][c]=='.' for c in range(x,x+n)):
            for c in range(x,x+n): s.g[9][c]='^'
    def arch(s,x0,w,pillars):
        g=s.g
        for c in range(x0,x0+w): g[7][c]='#'
        g[7][x0-1]='/';g[7][x0+w]='\\'
        g[8][x0-2]='/';g[8][x0-1]='#';g[8][x0+w]='#';g[8][x0+w+1]='\\'
        g[9][x0-3]='/';g[9][x0-2]=g[9][x0-1]='#';g[9][x0+w]=g[9][x0+w+1]='#';g[9][x0+w+2]='\\'
        for p in pillars:
            for r in (8,9): g[r][p]=g[r][p+1]='#'
    def setrow(s,r,txt):
        assert len(txt)==s.W,(s.rid,r,len(txt));s.g[r]=list(txt)
    # ---------- placement helpers
    def stand_ok(s,x,y):
        g=s.g
        if x<2 or x>=s.W-2 or y<3 or y>=len(g)-1: return False
        return g[y][x] in '#=' and g[y-1][x]=='.' and g[y-2][x]=='.'
    def ground(s,x,y=None,gap=3,lst=None):
        y=s.floor if y is None else y
        lst=s.occ if lst is None else lst
        for o in range(0,60):
            for d in ((0,) if o==0 else (o,-o)):
                xx=x+d
                if s.stand_ok(xx,y) and all(abs(xx-a)>=gap or abs(y-b)>2 for a,b in lst):
                    lst.append((xx,y));return xx
        raise Exception('no ground %s %s %s'%(s.rid,x,y))
    def air(s,x,y,gap=5):
        for o in range(0,60):
            for d in ((0,) if o==0 else (o,-o)):
                xx=x+d
                if 2<=xx<s.W-2 and all(s.g[yy][xx]=='.' for yy in (y-1,y,y+1)) and all(abs(xx-a)>=gap or abs(y-b)>2 for a,b in s.occa):
                    s.occa.append((xx,y));return xx
        raise Exception('no air %s %s %s'%(s.rid,x,y))
    def platspot(s,x,row=None):
        best=None
        for i,(px,r,L) in enumerate(s.plats):
            if i in s.used or (row is not None and r!=row): continue
            d=abs(px+L//2-x)
            if best is None or d<best[0]: best=(d,i,px+L//2,r)
        if best is None: raise Exception('no plat %s %s %s'%(s.rid,x,row))
        s.used.add(best[1]);return [best[2],best[3]]
    def pos(s,x,y=None,plat=False,row=None,gap=3,lst=None):
        if plat: return s.platspot(x,row)
        yy=s.floor if y is None else y
        return [s.ground(x,yy,gap,lst),yy]
    def add(s,e): s.ents.append(e);return e
    def minion(s,kind,x,y=None,patrol=40,chase=False,plat=False,row=None,**kw):
        hp,gold,fly,kin=KIND[kind]
        if fly: yy=y or 5;at=[s.air(x,yy),yy]
        else: at=s.pos(x,y,plat,row)
        e={'type':'minion','kind':kind,'at':at,'hp':round(hp*ZM[s.zone]),'gold':round(gold*GM[s.zone]),'patrol':patrol}
        if chase:e['chase']=True
        if kin:e['kin']=True
        e.update(kw);return s.add(e)
    def elite(s,kind,x,set_piece,y=None,patrol=40,plat=False,row=None,drops=None,**kw):
        e=s.minion(kind,x,y,patrol,False,plat,row,elite=True,set_piece=set_piece,**kw)
        e['arena']=[max(3,e['at'][0]-12),min(s.W-4,e['at'][0]+12)]
        if drops:e['drops']=drops
        return e
    def pickup(s,kind,x,y=None,plat=False,row=None,**kw):
        at=s.pos(x,y,plat,row,2,s.occp)
        if not plat:
            yy=at[1]
            while any(abs(at[0]-a)<2 and at[1]==b for a,b in s.occ):
                s.occp.remove((at[0],yy)); at=s.pos(at[0]+2,y,plat,row,2,s.occp)
        e={'type':'pickup','kind':kind,'at':at};e.update(kw);return s.add(e)
    def npc(s,role,x,dlg,prompt,dlg_pal='',**kw):
        e={'type':'npc','role':role,'at':s.pos(x,None,False,None,2),'dlg':dlg,'dlg_pal':dlg_pal,'prompt':prompt};e.update(kw);return s.add(e)
    def save(s,x,plat=False,row=None): return s.add({'type':'save','at':s.pos(x,None,plat,row,2)})
    def prop(s,kind,x,dlg=None,prompt='',y=None,plat=False,row=None,**kw):
        e={'type':'story_prop','kind':kind,'at':s.pos(x,y,plat,row,2)}
        if dlg:e['dlg']=dlg
        e['prompt']=prompt;e.update(kw);return s.add(e)
    def villager(s,kind,x,label,**kw):
        e={'type':'villager','kind':kind,'at':s.pos(x,None,False,None,2),'label':label};e.update(kw);return s.add(e)
    def boss(s,bid,x,mini=False,**kw):
        e={'type':'boss','id':bid,'at':s.pos(x,None,False,None,3)}
        if mini:e['mini']=True
        e.update(kw);s.boss_id=bid;return s.add(e)
    def lever(s,lid,label,x,plat=False,row=None,**kw):
        e={'type':'puzzle_lever','id':lid,'label':label,'at':s.pos(x,None,plat,row,2)};e.update(kw);return s.add(e)
    def gate(s,gid,req,x,y):
        return s.add({'type':'puzzle_gate','id':gid,'req':req,'at':[x,y]})
    def out(s,exits,entries,mp,msz):
        d={'name':s.name,'theme':s.theme,'zone':s.zone,'map_pos':mp,'map_size':msz,
           'map':[''.join(r) for r in s.g],'entries':entries,'exits':exits,'entities':s.ents,'boss_id':s.boss_id}
        d.update(s.extra);return d

CH=[]
def R(rid,name,kind,W,theme,zone,**o):
    b=B(rid,name,kind,W,theme,zone,**o);CH.append(b);return b
FIRE={'type':'creeping_fire','from':'left','speed_tiles_per_s':1.1,'damage_per_s':8}

# ================= PROLOGUE (pure escape, 10 enemies total) =================
b=R('chaos_slums','Burning Slums','H',70,'chaos','prologue',units=2,back=False,left_wall=True,fwd_rows=(5,6,7,8,9),fwd_rect=[68,5,2,5],arrive=('start',[6,10]))
for x,r in((25,5),(37,5),(57,6)): b.plat(x,r)
b.mound(13,6);b.mound(33,8);b.mound(53,6);b.spikes(26,3);b.spikes(46,3);b.spikes(65,3)
b.minion('ROOT_PEASANT',17,y=7,patrol=36);b.minion('VAMPIRE_BAT',31,patrol=60);b.minion('GHOUL',46,chase=True,patrol=44)
b.pickup('GOLD_COINS',26,plat=True);b.pickup('POTION_VIAL',58,plat=True)
b.villager('PANICKED',8,'Villager',line='Help! The roots are coming out of the ground!')
b.villager('PANICKED',29,'Villager',line='The granary is burning! Run east!')
b.extra['hazards']=[FIRE]

b=R('chaos_square','Square of the Culling','H',70,'chaos','prologue',units=2,back=False,fwd_rows=(5,6,7,8,9),fwd_rect=[68,5,2,5],arrive=('left',[3,10]))
for x,r in((14,5),(40,5),(58,6)): b.plat(x,r)
b.mound(24,6);b.mound(55,6);b.spikes(35,3);b.spikes(47,3);b.spikes(66,2)
b.save(6)
b.minion('SKELETON',16,chase=True,patrol=48);b.minion('CULTIST_ACOLYTE',28,y=7,patrol=30)
b.minion('VAMPIRE_BAT',36,patrol=65);b.minion('CURSED_IMP',44,chase=True,patrol=50)
b.pickup('GOLD_COINS',15,plat=True);b.pickup('HEALTH_POTION',41,plat=True)
b.villager('PANICKED',21,'Mina',dlg='choice_rescue',on_rescue_fire_advance_tiles=4)
b.extra['hazards']=[FIRE]

b=R('chaos_gate_run','Barricade Road','H',65,'chaos','prologue',units=2,back=False,fwd_rows=(4,5,6,7,8,9),fwd_rect=[63,4,2,6],arrive=('left',[2,10]))
for x,r in((15,5),(38,5),(56,6)): b.plat(x,r)
b.mound(13,5);b.mound(37,5);b.spikes(25,3);b.spikes(50,3)
b.minion('THORN_HOUND',16,y=7,chase=True,patrol=45);b.minion('SKELETON',29,chase=True,patrol=48);b.minion('CURSED_IMP',47,chase=True,patrol=42)
b.pickup('POTION_VIAL',39,plat=True)
b.add({'type':'cameo','id':'morvane_ridge','at':[50,4],'dlg':'morvane_cameo_1','trigger_x':40})
b.add({'type':'trigger','id':'pendant_first_glow','dlg':'pendant_first_glow','rect':[58,4,2,6],'once':True})
b.extra['hazards']=[FIRE]

# ================= JAWS =================
b=R('camp','Jaws I: Outer Gate Camp','H',40,'outer','jaws',units=2,back=False,ceiling=False,fwd_rows=(5,6,7,8,9),arrive=('start',[3,10]))
b.plat(24,7);b.plat(33,6)
b.save(5)
D=['default']
b.npc('ELARA_HERBALIST',8,'elara_intro','[E] Elara (Heal / Book of Names)',present_in=D)
b.npc('BRAM_BLACKSMITH',11,'bram_tier1','[E] Bram (Forge)','bram_tier3',present_in=D)
b.npc('VEX_PEDDLER',14,'vex_intro','[E] Vex (Shop)',present_in=D)
b.npc('SIR_ALDRIC_MENTOR',17,'aldric_intro','[E] Sir Aldric (Training)',dlg_after_warden='aldric_act2',present_in=D)
b.villager('CHILD_LANTERN',20,'Young Survivor',line='Kael... Aunt Senna and Mr. Dorin never came back from the village...',present_in=D)
b.villager('WOUNDED',22,'Old Survivor',line='Only the Sanctuary Altar holds back the roots. Careful on the Bridge.',present_in=D)
b.add({'type':'dummy','at':[b.ground(26,gap=2),10],'present_in':D})
b.minion('ROOT_PEASANT',31,patrol=40)
b.pickup('GOLD_COINS',25,plat=True);b.pickup('ANTIDOTE_LEAF',28)
b.extra['state_overrides']={
 'abandoned':{'condition':'boss_warden_defeated','remove_entity_types':['npc','dummy','villager','save'],
  'note':'After the Warden the camp is evacuated to throat_3. Never needs a revisit, so no backtracking.',
  'add':[{'type':'story_prop','kind':'DEBRIS','at':[12,10],'prompt':''},{'type':'story_prop','kind':'DEBRIS','at':[19,10],'prompt':''}]}}

b=R('gatehouse','Jaws II: Gatehouse','H',40,'outer','jaws',units=2)
for x,r in((6,6),(21,5),(30,7)): b.plat(x,r)
b.prop('SIGN',4,'gatehouse_sign',"[E] Aldric's Notice")
b.minion('ROOT_PEASANT',10,patrol=36);b.minion('BARK_SENTRY',16,patrol=40);b.minion('ROOT_LASHER',24,patrol=0);b.minion('BARK_SENTRY',28,patrol=40);b.minion('ROOT_LASHER',34,patrol=0)
b.lever('gatehouse_roots','Root Node',21,plat=True,activate='strike');b.lever('gatehouse_roots','Root Node',12,activate='strike')
b.gate('gatehouse_roots',2,36,9)
b.pickup('GIFT_BOTTLE',6,plat=True,note_id='vespera_gift_1');b.pickup('POTION_VIAL',19);b.pickup('GOLD_COINS',30,plat=True);b.pickup('ANTIDOTE_LEAF',3)

b=R('bridge','Jaws III: Outer Wall Bridge','H',40,'outer','jaws',units=2)
b.arch(11,18,[15,23]);b.plat(18,4)
b.minion('SKELETON',5,patrol=40);b.elite('TITHE_COLLECTOR',12,'tithe_duel',patrol=0,drops=['BRIDGE_IRON'])
b.minion('ROOT_PEASANT',22,y=7,patrol=60);b.minion('VAMPIRE_BAT',14,patrol=60)
b.lever('bridge_gate','Gate Lever',19,plat=True);b.gate('bridge_gate',1,37,9)
b.pickup('POTION_VIAL',26,y=7)
for x in(7,20,33): b.pickup('BRIDGE_IRON',x)
b.prop('COCOON',36,'cocoon_act1','[E] Root Cocoon',stage=0,safe_radius=10)

b=R('bridge_keep',"Jaws IV: Keeper's Toll",'H',40,'outer','jaws',units=2,door_left=True,door_right=True)
b.plat(10,6);b.plat(26,6)
b.boss('bridge_keeper',27,mini=True,drops=['WRAITH_BONE'],intro_dlg='bridge_keeper_intro',outro_dlg='bridge_keeper_outro')
b.pickup('ANTIDOTE_LEAF',9,plat=True)

b=R('tower','Jaws V: Outer Wall Tower','VA',20,'outer','jaws',units=1,secret=True)
b.minion('SKELETON',5,y=34);b.minion('VAMPIRE_BAT',10,y=22,patrol=50);b.minion('VAMPIRE_BAT',6,y=13,patrol=40)
b.minion('BARK_SENTRY',10,plat=True,row=28);b.minion('ROOT_LASHER',10,plat=True,row=20,patrol=0);b.minion('ROOT_LASHER',10,plat=True,row=12,patrol=0)
b.minion('CURSED_IMP',10,plat=True,row=8,patrol=18)
b.elite('SPORE_GARDENER',9,'spore_garden',plat=True,row=24,patrol=0)
b.pickup('CRIMSON_HEART',14,plat=True,row=14);b.pickup('POTION_VIAL',10,plat=True,row=18);b.pickup('ANTIDOTE_LEAF',14,plat=True,row=6)

sec=B('secret','Hidden Armory','SEC',20,'outer','jaws',units=1,back=False,fwd=False)
for r in(8,9): sec.g[r][18]=sec.g[r][19]='.'
sec.pickup('ARMOR_RELIC',6);sec.pickup('WALL_CHICKEN',10)
sec.pickup('TREASURE_CHEST',13,note_id='note_tax_ledger')

b=R('warden_vigil',"Jaws VI: Warden's Vigil",'H',20,'outer','jaws',units=1,back_rows=(3,4,5),arrive_y=6)
b.save(10);b.npc('SIR_ALDRIC_MENTOR',5,'aldric_vigil','[E] Sir Aldric (Riposte Lesson)',present_in=['default'])
b.npc('ELARA_HERBALIST',8,'elara_vigil','[E] Elara (Heal / Book of Names)')
b.add({'type':'dummy','mode':'riposte_trial','hits_required':3,'opens':'vigil_gate','at':[b.ground(13,gap=2),10]})
b.gate('vigil_gate',1,17,9);b.pickup('ANTIDOTE_LEAF',15);b.pickup('WALL_CHICKEN',7)

b=R('warden',"Jaws VII: Warden's Arena",'H',20,'outer','jaws',units=1,door_right=True)
b.boss('warden',13);b.pickup('LORE_NOTE',15,note_id='note_warden_oath')

# ================= THROAT =================
b=R('throat_1',"Throat I: Hunters' Checkpoint",'H',40,'throat','throat',units=2)
for x,r in((8,6),(18,5),(30,6)): b.plat(x,r)
b.mound(16,6)
b.minion('ROOT_PEASANT',6,patrol=36);b.minion('HUNTER_BEAK',12,patrol=40);b.minion('ORDER_CROSSBOW',20,plat=True,patrol=0)
b.minion('HUNTER_BEAK',26,patrol=40);b.minion('ROOT_LASHER',33,patrol=0)
b.pickup('POTION_VIAL',9,plat=True);b.pickup('POTION_VIAL',31,plat=True);b.pickup('ANTIDOTE_LEAF',36)
b.pickup('LORE_NOTE',22,note_id='note_forge_requisition')
b.add({'type':'cameo','id':'morvane_ridge_2','at':[30,3],'dlg':'morvane_cameo_2','trigger_x':22})

b=R('throat_2',"Throat II: Hunter Captain's Hall",'H',40,'throat','throat',units=2,door_left=True,door_right=True)
b.plat(12,6);b.plat(24,6)
b.pickup('LORE_NOTE',8,note_id='note_hunter_dispatch')
b.boss('hunter_captain',27,mini=True,drops=['WRAITH_BONE'],intro_dlg='hunter_captain_intro',outro_dlg='hunter_captain_outro')
b.pickup('ANTIDOTE_LEAF',13,plat=True)

b=R('throat_3','Throat III: Refugee Alcove','H',40,'throat','throat',units=2)
b.plat(12,6);b.plat(26,6)
b.add({'type':'wave_defense','id':'alcove_siege','first_visit_only':True,'precondition':'boss_hunter_captain_defeated',
 'at':[20,10],'defend':[{'who':'bram','at_x':7},{'who':'aldric','at_x':33}],'duration_s':90,
 'waves':[
  {'spawn':[{'kind':'HUNTER_BEAK','n':2,'from':'left'},{'kind':'ORDER_CROSSBOW','n':1,'from':'right','y':6}]},
  {'spawn':[{'kind':'HUNTER_BEAK','n':2,'from':'right'},{'kind':'BARK_SENTRY','n':1,'from':'left'}]},
  {'spawn':[{'kind':'HUNTER_BEAK','n':2,'from':'both'},{'kind':'ORDER_CROSSBOW','n':2,'from':'both','y':6}]}],
 'on_clear':'siege_choice','intro_dlg':'siege_intro'})
b.save(20,plat=False)
b.npc('VEX_PEDDLER',4,'vex_throat3','[E] Vex (Shop)',present_if='siege_resolved')
b.npc('BRAM_BLACKSMITH',7,'bram_throat3','[E] Bram (Forge)','bram_tier3',present_if="siege_resolved and siege_loss != 'bram'")
b.npc('ELARA_HERBALIST',15,'elara_throat3','[E] Elara (Heal / Book of Names)',present_if='siege_resolved')
b.npc('SIR_ALDRIC_MENTOR',33,'aldric_throat3','[E] Sir Aldric (Training)',present_if="siege_resolved and siege_loss != 'aldric'")
b.pickup('GIFT_BOTTLE',26,plat=True,note_id='vespera_gift_2');b.pickup('WALL_CHICKEN',36)

# ================= STOMACH =================
b=R('descent','Stomach I: Catacomb Well','VD',20,'catacomb','stomach',units=1)
b.minion('GHOUL',10,plat=True,row=14,patrol=40);b.minion('VAMPIRE_BAT',8,y=19,patrol=50);b.minion('THORN_HOUND',13,y=34,patrol=50)
b.minion('VAT_LEECH',10,plat=True,row=24,patrol=30);b.minion('VAT_LEECH',10,plat=True,row=30,patrol=30)
b.elite('BLOOD_SIPHON',9,'siphon_hunt',plat=True,row=18,patrol=55)
b.pickup('CRIMSON_HEART',12,plat=True,row=22);b.pickup('POTION_VIAL',10,plat=True,row=28);b.pickup('ANTIDOTE_LEAF',14,plat=True,row=32)

b=R('crypt','Stomach II: Hall of Tombs','H',60,'catacomb','stomach',units=3)
b.mound(12,6)
for x,r in((22,7),(26,5),(35,6)): b.plat(x,r)
b.plat(44,4,5)
b.minion('GHOUL',6,patrol=40);b.minion('ROOT_PEASANT',15,y=7,patrol=30);b.minion('SKELETON',9,patrol=30);b.minion('VAMPIRE_BAT',17,y=4,patrol=60)
b.minion('VAT_LEECH',44,patrol=30);b.elite('TITHE_COLLECTOR',50,'tithe_duel',patrol=0);b.minion('THORN_HOUND',55,patrol=50)
b.minion('BOTTLE_WRAITH',57,y=4,patrol=40)
b.lever('crypt_vats','Vat Valve I',23,plat=True,row=7);b.lever('crypt_vats','Vat Valve II',38)
b.gate('crypt_vats',2,45,4)
b.pickup('TREASURE_CHEST',47,plat=True,row=4,note_id='note_crypt_recipe')
b.prop('COCOON',31,'cocoon_act2','[E] Humming Cocoon',stage=1,safe_radius=10)
b.pickup('ANTIDOTE_LEAF',24);b.pickup('POTION_VIAL',37,plat=True)

b=R('vat_hall','Stomach III: Vat Hall','H',40,'catacomb','stomach',units=2)
for x,r in((8,6),(16,5),(25,6),(32,5)): b.plat(x,r)
b.save(5)
b.prop('SIGN',3,'vat_hall_sign','[E] Chalk Notes')
b.prop('VAT_RED',10,'',"[E] Red Vat",id='vat_red',plat=True);b.prop('VAT_GREEN',18,'',"[E] Green Vat",id='vat_green',plat=True);b.prop('VAT_BLUE',27,'',"[E] Blue Vat",id='vat_blue',plat=True)
b.add({'type':'puzzle_sequence','id':'vat_order','targets':['vat_red','vat_green','vat_blue'],'hint_note':'note_crypt_recipe','fail':'vent_acid','reward':'vat_alcove'})
b.minion('BOTTLE_WRAITH',14,y=3,patrol=40);b.minion('VAT_LEECH',14,patrol=30);b.minion('VAT_LEECH',22,patrol=30)
b.minion('SKELETON',30,patrol=40);b.elite('SPORE_GARDENER',35,'spore_garden',patrol=0)
b.pickup('ANTIDOTE_LEAF',38,locked_by='vat_order');b.pickup('CRIMSON_HEART',34,plat=True,row=5,locked_by='vat_order')

b=R('distillery','Stomach IV: Distillery','H',40,'catacomb','stomach',units=2)
for x,r in((10,6),(20,5)): b.plat(x,r)
b.pickup('LORE_NOTE',8,note_id='note_physician_initials')
b.prop('LABEL_SHELF',13,'distillery_labels','[E] Labelled Bottles')
b.minion('BOTTLE_WRAITH',17,y=3,patrol=40);b.minion('VAT_LEECH',18,patrol=30)
b.elite('DISTILLER_ADEPT',27,'cage_rescue',patrol=30)
b.add({'type':'captive','who':'siege_loss','at':[b.ground(35,gap=2),10],'dlg':'captive_rescue','locked_by':'cage_rescue'})
b.pickup('ANTIDOTE_LEAF',24,plat=True)

b=R('vespera','Stomach V: Blood Laboratory','H',40,'catacomb','stomach',units=2,door_right=True)
b.boss('vespera',28);b.pickup('LORE_NOTE',33,note_id='note_vespera_journal')

# ================= VEINS (chase) =================
b=R('veins_1','Veins I: The Climb','VA',20,'veins','veins',units=1)
b.add({'type':'chase','id':'veins_chase_1','pursuer':'CULL_LINE','dir':'up','speed_tiles_per_s':1.6,'start':[10,36],'activate':'on_enter','pulse_stall_s':3})
b.minion('PULSE_WORM',9,plat=True,row=28,patrol=30);b.minion('PULSE_WORM',9,plat=True,row=16,patrol=30)
b.minion('PLATELET_SWARM',8,y=22,patrol=50);b.minion('PLATELET_SWARM',12,y=10,patrol=50)
b.minion('CLOT_BRUTE',9,plat=True,row=24,patrol=20)
for x,y in((10,30),(6,20),(12,12)):
    b.add({'type':'moving_platform','at':[x,y],'axis':'y','range':4,'period_s':3.0,'len':3})
b.pickup('ANTIDOTE_LEAF',14,plat=True,row=6)

b=R('veins_2','Veins II: The Fall','VD',20,'veins','veins',units=1)
b.add({'type':'chase','id':'veins_chase_2','pursuer':'CULL_LINE','dir':'down','speed_tiles_per_s':1.8,'start':[10,0],'activate':'on_enter','pulse_stall_s':3})
b.add({'type':'cameo','id':'morvane_veins','at':[10,6],'dlg':'morvane_cameo_3','trigger_x':0})
for x,y,w,h,dx,dy in((3,14,6,4,1,0),(10,22,6,4,-1,0),(4,28,8,4,1,1)):
    b.add({'type':'vein_current','rect':[x,y,w,h],'push':[dx,dy],'force':2.5})
b.minion('PULSE_WORM',10,plat=True,row=16,patrol=30);b.minion('PLATELET_SWARM',9,y=26,patrol=50);b.minion('CLOT_BRUTE',10,plat=True,row=30,patrol=20)
b.add({'type':'captive','who':'vex','at':b.platspot(10,22),'dlg':'vex_trapped_choice','cost_s':4,'fail_flag':'vex_left'})
b.pickup('GIFT_BOTTLE',12,plat=True,row=32,note_id='vespera_gift_3')

# ================= HEART =================
b=R('sanctuary','Heart I: Sanctuary Chamber','H',20,'royal','heart',units=1)
b.save(10);b.extra['safe_zone']=True
b.npc('VEX_PEDDLER',6,'vex_act3','[E] Vex (Shop)',act3_free_herb=True,present_if="not vex_left")
b.npc('ELARA_HERBALIST',8,'elara_sanctuary','[E] Elara (Heal / Book of Names)')
b.npc('BRAM_BLACKSMITH',14,'bram_tier2','[E] Bram (Forge)','bram_tier3')
b.npc('SIR_ALDRIC_MENTOR',16,'aldric_sanctuary','[E] Sir Aldric',present_if="siege_loss != 'aldric' or captive_freed")
b.pickup('ANTIDOTE_LEAF',12)

b=R('gallery','Heart II: Royal Gallery','H',60,'royal','heart',units=3)
b.setrow(6,"##................./###################\\..................##")
b.setrow(7,"................../#####################\\...................")
b.setrow(8,"................./###..##.........##..###\\..................")
b.setrow(9,"................/####..##.........##..####\\.................")
b.minion('SKELETON',8,patrol=40);b.minion('STONE_HANDMAIDEN',13,patrol=0,dormant=True)
b.elite('MIRROR_PENITENT',36,'mirror_duel',y=6,patrol=30)
b.minion('CULTIST_ACOLYTE',46,patrol=30);b.minion('CURSED_IMP',52,patrol=40);b.minion('STONE_HANDMAIDEN',56,patrol=0,dormant=True)
b.minion('MEDUSA_HEAD',48,y=4,patrol=80);b.minion('MEDUSA_HEAD',40,y=3,patrol=80)
b.prop('STATUE',21,'','',y=6);b.prop('STATUE',38,'','',y=6)
b.prop('COCOON',24,'cocoon_act3','[E] Root Cocoon',y=6,stage=2,safe_radius=10)
b.pickup('LORE_NOTE',32,y=6,note_id='note_gallery_ladies');b.pickup('CRIMSON_HEART',28,y=6);b.pickup('ANTIDOTE_LEAF',15)

b=R('gallery_wing',"Heart III: Handmaidens' Wing",'H',40,'royal','heart',units=2)
b.plat(7,5);b.plat(24,5);b.plat(30,6)
b.solid(13,6,8,1);b.solid(20,7,1,3)
b.add({'type':'pendant_gate','id':'queens_dressing_room','charge_req':25,'at':[13,9]})
b.pickup('PENDANT_FRAGMENT',16,locked_by='queens_dressing_room')
b.minion('STONE_HANDMAIDEN',25,patrol=0,dormant=True);b.minion('STONE_HANDMAIDEN',29,patrol=0,dormant=True)
b.minion('CHOIR_WRAITH',17,y=4,patrol=60);b.minion('CHOIR_WRAITH',27,y=3,patrol=60);b.minion('MEDUSA_HEAD',22,y=3,patrol=80)
b.save(35);b.pickup('ANTIDOTE_LEAF',9,plat=True)
b.add({'type':'tutorial','id':'pendant_lesson','dlg':'pendant_lesson','rect':[3,7,6,3],'once':True})

b=R('clock','Heart IV: Clock Tower','VA',20,'clock','heart',units=1)
b.plat(3,6,5)
b.lever('clock_gear','Gear Lock',4,plat=True,row=16)
b.gate('clock_gear',1,17,5)
b.minion('MEDUSA_HEAD',10,y=20,patrol=60);b.minion('MEDUSA_HEAD',8,y=10,patrol=60);b.minion('VAMPIRE_BAT',12,y=28,patrol=50)
b.minion('CHOIR_WRAITH',9,y=14,patrol=60)
b.elite('MIRROR_PENITENT',10,'mirror_duel',plat=True,row=22,patrol=30)
b.pickup('POTION_VIAL',10,plat=True,row=12);b.pickup('BEHEMOTH_PLATE',5,plat=True,row=6)
b.save(15,plat=True,row=6)
for x,y in((6,30),(12,18),(8,10)):
    b.add({'type':'moving_platform','at':[x,y],'axis':'x','range':5,'period_s':2.4,'len':3,'beat_synced':True})

b=R('chapel',"Heart V: Inquisitor's Chapel",'H',40,'royal','heart',units=2,back_rows=(3,4,5),arrive_y=6,door_right=True)
b.boss('morvane',28);b.pickup('LORE_NOTE',33,note_id='note_morvane_orders');b.pickup('ANTIDOTE_LEAF',20)

# ================= BELLY =================
b=R('approach','Belly I: Sanctum Gate','H',40,'sanctum','belly',units=2)
b.plat(24,6);b.save(5)
b.npc('ELARA_HERBALIST',9,'elara_act4','[E] Elara (Heal / Book of Names)')
b.npc('BRAM_BLACKSMITH',13,'bram_tier3','[E] Bram (Forge)','bram_tier3')
b.npc('SIR_ALDRIC_MENTOR',17,'aldric_approach','[E] Sir Aldric',present_if="siege_loss != 'aldric' or captive_freed")
b.pickup('LORE_NOTE',22,note_id='note_malgoth_diary');b.pickup('CRIMSON_HEART',24,plat=True);b.pickup('ANTIDOTE_LEAF',20)

b=R('root_garden','Belly II: Root Garden','H',60,'sanctum','belly',units=3)
b.mound(18,6);b.mound(40,6)
for x,r in((8,6),(28,5),(48,6)): b.plat(x,r)
b.minion('GRAFT_KNIGHT',10,patrol=40);b.minion('ROOT_PEASANT',21,y=7,patrol=30)
b.minion('SEED_EATER',30,patrol=40);b.minion('BLOOM_TURRET',29,plat=True,row=5,patrol=0)
b.elite('BLOOD_SIPHON',36,'siphon_hunt',patrol=55);b.minion('THORN_HOUND',43,y=7,patrol=40)
b.minion('GRAFT_KNIGHT',52,patrol=40);b.elite('TITHE_COLLECTOR',56,'tithe_duel',patrol=0)
b.minion('BLOOM_TURRET',49,plat=True,row=6,patrol=0)
b.pickup('ANTIDOTE_LEAF',5);b.pickup('CRIMSON_HEART',9,plat=True)
b.add({'type':'tutorial','id':'kin_hint','dlg':'root_garden_kin','rect':[3,7,6,3],'once':True})

b=R('gardener_arena',"Belly III: Gardener's Arena",'H',40,'sanctum','belly',units=2,door_left=True,door_right=True)
b.plat(10,6);b.plat(26,6)
b.boss('root_gardener',26,mini=True,drops=['SEED_SHARD'],intro_dlg='gardener_intro',outro_dlg='gardener_outro')
b.pickup('ANTIDOTE_LEAF',9,plat=True)

b=R('memory',"Belly IV: The Queen's Memory",'H',20,'sanctum','belly',units=1)
b.save(4);b.prop('STATUE',6,'','');b.pickup('ANTIDOTE_LEAF',8)
b.prop('PENDANT_SHRINE',10,'','')
b.prop('COCOON',14,'cocoon_act4',"[E] Lira's Cocoon",stage=3)

b=R('throne',"Belly V: Malgoth's Throne",'H',40,'sanctum','belly',units=2,fwd=False)
b.boss('malgoth',30)

# ================= ASSEMBLE =================
rooms={}
cur=-6
lvl=3
pos={}
for b in CH:
    if b.rid in('tower','descent','veins_1','clock','chapel','warden_vigil','throat_1'): lvl=1
    if b.rid in('crypt','sanctuary'): lvl=3
    if b.kind in('VA','VD'): mp=[cur,1];msz=[1,3]
    else: mp=[cur,lvl];msz=[b.units,1]
    pos[b.rid]=(mp,msz);cur+=msz[0]
n=len(CH)
for i,b in enumerate(CH):
    prev=CH[i-1] if i>0 else None;nxt=CH[i+1] if i<n-1 else None
    ex=[];en={}
    en[b.arrive[0]]=b.arrive[1]
    if nxt and nxt.has_back: en[b.back[0]]=b.back[1]
    if b.has_back and prev: ex.append({'rect':b.back_rect,'to':prev.rid,'entry':prev.back[0]})
    if b.has_fwd and nxt: ex.append({'rect':b.fwd_rect,'to':nxt.rid,'entry':nxt.arrive[0]})
    en.update(b.extra_entries);ex+=b.extra_exits
    rooms[b.rid]=b.out(ex,en,*pos[b.rid])
tp=pos['tower'][0]
rooms['secret']=sec.out([{'rect':[19,8,1,2],'to':'tower','entry':'secret'}],{'right':[17,10]},[tp[0]-1,1],[1,1])
rooms={k:rooms[k] for k in [b.rid for b in CH]+['secret']}
data={'version':2,'start_room':'chaos_slums','rooms':rooms}
json.dump(data,open(sys.argv[1],'w'),indent=1)

# ================= VALIDATION & REPORT =================
errs=[]
adj=defaultdict(list)
for rid,r in rooms.items():
    for e in r['exits']:
        if e['to'] not in rooms: errs.append('missing room %s->%s'%(rid,e['to']));continue
        if e['entry'] not in rooms[e['to']]['entries']: errs.append('missing entry %s->%s:%s'%(rid,e['to'],e['entry']))
        adj[rid].append(e['to'])
seen={'chaos_slums'};q=deque(['chaos_slums'])
while q:
    u=q.popleft()
    for v in adj[u]:
        if v not in seen: seen.add(v);q.append(v)
if seen!=set(rooms): errs.append('unreachable: %s'%(set(rooms)-seen))
for rid,r in rooms.items():
    h=len(r['map']);w=len(r['map'][0])
    if any(len(row)!=w for row in r['map']): errs.append('ragged '+rid)
    for e in r['exits']:
        x,y,ww,hh=e['rect']
        if x+ww>w or y+hh>h: errs.append('exit oob '+rid+str(e['rect']))
    for en,(x,y) in r['entries'].items():
        if not(0<=x<w and 0<=y<h): errs.append('entry oob %s %s'%(rid,en))
    for e in r['entities']:
        if 'at' in e:
            x,y=e['at']
            if not(0<=x<w and 0<=y<h): errs.append('ent oob %s %s'%(rid,e))
    for e in r['entities']:
        if e.get('safe_radius'):
            for m in r['entities']:
                if m['type']=='minion' and abs(m['at'][0]-e['at'][0])<=e['safe_radius'] and abs(m['at'][1]-e['at'][1])<=5:
                    errs.append('minion in safe radius %s %s'%(rid,m['kind']))
print('ERRORS:',errs if errs else 'none')
zones=defaultdict(lambda:{'rooms':0,'minions':0,'elites':0,'hp':[]})
for rid,r in rooms.items():
    z=r['zone'];zones[z]['rooms']+=1
    for e in r['entities']:
        if e['type']=='minion':
            if e.get('elite'): zones[z]['elites']+=1
            else: zones[z]['minions']+=1
            zones[z]['hp'].append(e['hp'])
for z,v in zones.items():
    print(z,v['rooms'],'rooms',v['minions'],'minions',v['elites'],'elites','hp',min(v['hp']),'-',max(v['hp']))
order=[b.rid for b in CH]
anch=[]
for rid in order:
    r=rooms[rid]
    has_save=any(e['type']=='save' for e in r['entities'])
    if r['boss_id']:anch.append((rid,'BOSS'))
    elif has_save:anch.append((rid,'save'))
print('anchors:',anch)
for i in range(len(anch)-1):
    a,b2=anch[i],anch[i+1]
    ia,ib=order.index(a[0]),order.index(b2[0])
    cr=[rid for rid in order[ia+1:ib] if any(e['type']=='minion' for e in rooms[rid]['entities'])]
    print('%s(%s) -> %s(%s): %d rooms between, %d with combat'%(a[0],a[1],b2[0],b2[1],ib-ia-1,len(cr)))
print('total rooms',len(rooms))
