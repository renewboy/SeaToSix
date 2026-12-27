#include <algorithm>
#include <cmath>
#include <cstdint>
using namespace std;
static inline float sat(float a) {return min(1.f,max(0.f,a));}
static inline float s(float v){v=sat(v);return v*v*(3.f-2.f*v);}
static inline unsigned char cv(float v){return (unsigned char)(.5f+min(255.f,max(0.f,v)));}
extern "C" void stock(unsigned char *src,unsigned char *gl,int w,int h,int f,float shadows,float sub,float title,float fade,float glow,float warm,float tint){
    // Warm spectral shoulder; cool shadows and a restrained diffuse response to reflected sunlight.
    const float iw=1.f/w, ih=1.f/h;
    for(int y=0;y<h;y++){
        float v=(y+.5f)*ih, yy=v-.48f, y2=yy*yy;
        float base=1.f-.105f*y2;
        float scrim=1.f-sub*(.31f*s((v-.70f)*4.8f)+.1f*s((v-.846f)*8.f));
        float tl=title*s((v-.33f)*2.54f);
        for(int x=0;x<w;x++,src+=3,gl+=3){
            float u=(x+.5f)*iw-.5f;
            float vignette=base-.12f*u*u-.88f*y2*u*u;
            float lum=.114f*src[0]+.59f*src[1]+.296f*src[2];
            float low=1.-s((lum-9.f)/104.f), hi=s((lum-162.f)/93.f);
            float lift=shadows*low*(.21f+.79f*s(lum/35.f));
            float mult=(1.056f+shadows*.009f*low-.042f*hi)*vignette*scrim;
            float halation=(.068f+.06f*glow)*sat((gl[1]-.28f*gl[0]+.32f*gl[2]-142.f)*.0095f);
            float bb=(src[0]*.967f+lum*.033f)*mult-3.3f+9.f*low-4.4f*hi-3.f*warm+lift;
            float gg=(src[1]*.967f+lum*.033f)*mult-5.7f+6.8f*low+2.f*hi+lift*.85f;
            float rr=(src[2]*.967f+lum*.033f)*mult-6.f+2.4f*low+2.8f*warm+3.4f*hi+lift*.46f;
            bb+=halation*gl[0]*(1.-bb/260.f);gg+=halation*gl[1]*(1.-gg/270.f);rr+=halation*gl[2]*(1.-rr/287.f);
            if(tl>0.f){bb=bb*(1.-tl*.43f)+tl*20;gg=gg*(1.-tl*.47f)+tl*15;rr=rr*(1.-tl*.54f)+tl*2;}
            if(tint>0.f){bb+=(214.f-bb)*tint;gg+=(244.f-gg)*tint;rr+=(255.f-rr)*tint;}
            src[0]=cv(bb*fade);src[1]=cv(gg*fade);src[2]=cv(rr*fade);
        }
    }
}
