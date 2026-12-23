import wave,random,math,struct
random.seed(8)
for name,length in [('deal',.19),('chip',.34),('win',1.8),('room',8)]:
 with wave.open('art/'+name+'.wav','wb') as f:
  f.setparams((1,2,22050,0,'NONE',''))
  noise=0
  for i in range(int(length*22050)):
   t=i/22050
   n=random.uniform(-1,1)
   noise=.97*noise+.03*n
   if name=='deal': x=(n-noise)*.28*math.sin(math.pi*t/length)**2
   elif name=='room': x=noise*.17*min(1,t,length-t)
   else:
    x=0
    for j,h in enumerate([1900,2400,1700] if name=='chip' else [392,494,587,784,988]):
     u=t-j*(.068 if name=='chip' else .17)
     if u>=0:x+=.28*(math.sin(6.283*h*u)+.33*math.sin(12.59*h*u)+(.55*n if name=='chip' else 0))*math.exp(-u*(60 if name=='chip' else 4))
   f.writeframesraw(struct.pack('<h',int(30000*x)))
