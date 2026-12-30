"""Generate local, unsigned scanner fixtures. Coordinates in preview units (0.88 px/pt)."""
import json, random, hashlib
import cv2, fitz, numpy as np
from pathlib import Path
for manifest in ['sources.sha256','gold.sha256']:
    for line in Path(manifest).read_text().splitlines():
        sha, file=line.split()
        assert hashlib.sha256(Path(file).read_bytes()).hexdigest()==sha,file
gold=json.loads(Path('gold.json').read_text())
dest=Path("cases")
dest.mkdir(exist_ok=True)
fonts='/System/Library/Fonts/Supplemental/'
fields={
'campa':[(155,478,'CAMPER 590'),(159,517,'4'),(229,593,'11/07/2030'),(347,593,'18/07/2030'),(229,631,'15:00'),(347,631,'11:30')],
'swiss':[(190,142,'Exemple'),(190,156,'Lou'),(192,348,'12.08.2030 16h00 - 19.08.2030 09h30'),(191,364,'Lausanne'),(192,377,'1320 km'),(192,392,'1750 km'),(191,406,'43290 km'),(205,421,'980',8)],
'tcs':[(115,174,'13.06.2030',8.4),(115,186,'14:30',8.4),(115,198,'Testplatz',8.4),(115,233,'20.06.2030',8.4),(115,245,'09:15',8.4),(113,280,'6,12 m x 2,18 m x 2,84 m',7.9),(325,185,'220 km',8.4),(325,209,'+41 00 000 00 00',8.4),(325,221,'1250',8.4),(325,234,'3',8.4),(122,387,'51234',8)],
'mk':[(60,199,'Nora',8),(276,199,'Beispiel',8),(60,340,'Camper 604',8),(298,340,'10.08.2029',8),(393,340,'17.08.2029',8),(98,368,'10.08.2029',8),(193,368,'14:15',8),(319,368,'17.08.2029',8),(415,368,'09:20',8),(260,482,'7',8),(324,482,'115',8)],
'ober':[(260,239,'22.06.2029'),(260,267,'29.06.2029')],
'yes':[(112,370,'10h45',9),(345,370,'18 rue Exemple, Lyon',8.4),(356,438,'1650 EUR',9)],
'info':[(92,142,'17/08/2029',8),(164,142,'24/08/2029',8),(175,225,'990',8.5),(242,282,'396',8.5),(150,362,'594',8.5)],
'mobi':[(165,265,'Rosa Voorbeeld'),(261,564,'35210')],
'huren':[(132,340,'Bram Voorbeeld',8),(338,177,'06-07-2029',8),(338,195,'13-07-2029',8),(326,240,'845',8)],
'flaem':[(285,520,'31.08.2029',8.4),(399,520,'15:15',8.4),(285,533,'07.09.2029',8.4),(399,533,'08:35',8.4)]
}
erase={'huren':[(334,170,411,179),(334,188,411,197)]}
def degrade(im,seed):
    h,w=im.shape[:2]
    rng=np.random.default_rng(seed)
    target=np.float32([[21,87],[1002,12],[1071,1430],[97,1515]] if seed%2 else [[81,12],[1075,92],[993,1521],[12,1422]])
    mat=cv2.getPerspectiveTransform(np.float32([[0,0],[w,0],[w,h],[0,h]]),target)
    a=cv2.warpPerspective(im,mat,(1090,1530),borderValue=(80,89,99),flags=cv2.INTER_LINEAR)
    y,x=np.mgrid[:1530,:1090]
    light=0.91-0.44*np.exp(-((x-0.7*y+250)/380)**2)-0.07*y/1530
    a=cv2.GaussianBlur(a,(7,7),1.16)
    return np.clip(a*light[:,:,None]+rng.normal(0,6,a.shape[:2])[:,:,None],0,255).astype('uint8')
seed=593 if 'tcs' in gold else 482
for i,(k,(num,*_)) in enumerate(gold.items()):
    for hand in (False,True):
        doc=fitz.open(('info' if k=='mobi' else k)+'.pdf')
        if k=='mk': doc.bake(annots=False,widgets=True)
        if k=='info':
            first=doc[0]
            first.insert_text((11,14),'FIKTIV / TEST - CAMPERREADY',fontsize=7,color=(0.7,0,0))
            for x,y,t in fields['mobi']: first.insert_text((x/.88,y/.88),t,fontsize=9.5/.88,color=(0.07,.1,.2))
        page=doc[num-1]
        rng=random.Random(301+i)
        for rect in erase.get(k,[]):
            page.add_redact_annot(fitz.Rect(*(v/.88 for v in rect)),fill=(1,1,1))
        if k in erase: page.apply_redactions(images=0,graphics=0)
        page.insert_text((11,14),'FIKTIV  /  FICTIONAL  /  TEST  -  CAMPERREADY',fontsize=7,color=(0.7,0,0))
        file=fonts+('Bradley Hand Bold.ttf' if i%2==0 else 'Brush Script.ttf')
        font=fitz.Font(fontfile=file) if hand else None
        for x,y,s,*size in fields[k]:
            z=(size[0] if size else 9.5)/.88
            x/=.88
            y/=.88
            if not hand:
                page.insert_text((x,y),s,fontname="helv",fontsize=z,color=(0.07,.1,.2))
            else:
                z*=1.13 if i%2==0 else 1.22
                slope=rng.uniform(-.021,.021)
                for c in s:
                    sz=z*rng.uniform(.94,1.06)
                    page.insert_text((x,y+rng.uniform(-.45,.45)),c,fontname='ink',fontfile=file,fontsize=sz,color=(.06,.16,.51))
                    dx=font.text_length(c,fontsize=sz)*rng.uniform(.97,1.04)
                    x+=dx
                    y+=slope*dx
        if not hand and k!='mobi':
            path=dest/(k+'-pdf.pdf')
            doc.save(path,garbage=0,deflate=True)
            doc.close()
            doc=fitz.open(path)
            page=doc[num-1]
        pix=page.get_pixmap(matrix=fitz.Matrix(2500/page.rect.height,2500/page.rect.height),alpha=False)
        im=cv2.cvtColor(np.frombuffer(pix.samples,dtype=np.uint8).reshape(pix.height,pix.width,3),cv2.COLOR_RGB2BGR)
        for bad in (False,True):
            mode=('ink' if hand else 'print')+('Bad' if bad else '')
            assert cv2.imwrite(str(dest/(k+'-'+mode+'.jpg')),degrade(im,seed+i) if bad else im,[cv2.IMWRITE_JPEG_QUALITY,34 if bad else 94])
        doc.close()
