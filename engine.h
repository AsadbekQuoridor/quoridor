// quoridor.html dagi bot: o'sha tarmoq va qidiruv, C++ da
#pragma once
#include <algorithm>
#include <chrono>
#include <cmath>
#include <cstdint>
#include <cstring>
#include <memory>
#include <vector>
namespace qb {
using F=std::vector<float>;
const int DR[4]={-1,1,0,0},DC[4]={0,0,-1,1};
struct Game{int pos[2]={76,4},walls[2]={10,10},turn=0,ply=0;uint8_t h[64]={0},v[64]={0};};
inline bool bit(const uint8_t*m,int r,int c){return r>=0&&r<8&&c>=0&&c<8&&m[r*8+c];}
inline bool open(const Game&g,int x,int d){int r=x/9,c=x%9,nr=r+DR[d],nc=c+DC[d];
 if(nr<0||nr>8||nc<0||nc>8)return false;
 if(DR[d]){int w=std::min(r,nr);return !bit(g.h,w,c)&&!bit(g.h,w,c-1);}
 int w=std::min(c,nc);return !bit(g.v,r,w)&&!bit(g.v,r-1,w);}
inline int dist(const Game&g,int p){int goal=p?8:0,D[81],q[81],n=1;std::fill(D,D+81,-1);q[0]=g.pos[p];D[q[0]]=0;
 for(int i=0;i<n;i++){int x=q[i];if(x/9==goal)return D[x];
  for(int d=0;d<4;d++)if(open(g,x,d)){int y=x+DR[d]*9+DC[d];if(D[y]<0){D[y]=D[x]+1;q[n++]=y;}}}
 return -1;}
inline std::vector<int> legal(Game&g){std::vector<int>o;int me=g.pos[g.turn],op=g.pos[1-g.turn];
 for(int d=0;d<4;d++){if(!open(g,me,d))continue;int n=me+DR[d]*9+DC[d];
  if(n!=op){o.push_back(n);continue;}
  if(open(g,n,d)){o.push_back(n+DR[d]*9+DC[d]);continue;}
  for(int e=0;e<4;e++)if((e>>1)!=(d>>1)&&open(g,n,e))o.push_back(n+DR[e]*9+DC[e]);}
 if(!g.walls[g.turn])return o;
 for(int r=0;r<8;r++)for(int c=0;c<8;c++){int i=r*8+c;if(g.h[i]||g.v[i])continue;
  for(int k=0;k<2;k++){bool ok=k?(!bit(g.v,r-1,c)&&!bit(g.v,r+1,c)):(!bit(g.h,r,c-1)&&!bit(g.h,r,c+1));
   if(!ok)continue;uint8_t*m=k?g.v:g.h;m[i]=1;if(dist(g,0)>=0&&dist(g,1)>=0)o.push_back((k?145:81)+i);m[i]=0;}}
 return o;}
inline void play(Game&g,int a){if(a<81)g.pos[g.turn]=a;else{(a<145?g.h:g.v)[(a-81)%64]=1;g.walls[g.turn]--;}g.turn^=1;g.ply++;}
inline int winner(const Game&g){return g.pos[0]<9?0:g.pos[1]>=72?1:g.ply>=200?-1:2;}
inline int flip(const Game&g,int a){if(!g.turn)return a;if(a<81)return (8-a/9)*9+a%9;
 int b=a<145?81:145,i=a-b;return b+(7-(i>>3))*8+i%8;}

struct Net{
 std::vector<F>W;
 bool load(const uint8_t*u,size_t bytes){
  std::vector<int>S={7*0};S.clear();
  auto conv=[&](int k,int in,int out){S.push_back(k*k*in*out);S.push_back(out);};
  conv(3,8,96);for(int i=0;i<16;i++)conv(3,96,96);
  conv(1,96,8);S.push_back(648*209);S.push_back(209);conv(1,96,4);
  S.push_back(324*128);S.push_back(128);S.push_back(128);S.push_back(1);
  size_t o=0;W.clear();
  for(int n:S){if((o+n)*2>bytes)return false;F t(n);
   for(int i=0;i<n;i++,o++){int x=u[2*o]|(u[2*o+1]<<8),e=(x>>10)&31,m=x&1023;
    float f=e?std::ldexp(1+m/1024.f,e-15):std::ldexp((float)m,-24);t[i]=(x&32768)?-f:f;}
   W.push_back(std::move(t));}
  return o*2==bytes;}
 // t: [81 katak][kanal]
 F conv(const F&t,int i,int k,int in,int out)const{
  F y(81*out);const float*w=W[i].data();
  for(int p=0;p<81;p++)std::memcpy(&y[p*out],W[i+1].data(),out*4);
  int h=k/2;
  for(int r=0;r<9;r++)for(int c=0;c<9;c++){float*dst=&y[(r*9+c)*out];
   for(int a=0;a<k;a++)for(int b=0;b<k;b++){int rr=r+a-h,cc=c+b-h;if(rr<0||rr>8||cc<0||cc>8)continue;
    const float*src=&t[(rr*9+cc)*in],*ww=w+(a*k+b)*in*out;
    for(int j=0;j<in;j++){float s=src[j];if(s==0)continue;const float*q=ww+j*out;for(int z=0;z<out;z++)dst[z]+=s*q[z];}}}
  return y;}
 static void relu(F&v){for(float&x:v)x=x>0?x:0;}
 F fc(const F&x,int i)const{int n=W[i+1].size();F y=W[i+1];
  for(size_t a=0;a<x.size();a++){float s=x[a];if(s==0)continue;const float*w=&W[i][a*n];for(int b=0;b<n;b++)y[b]+=s*w[b];}
  return y;}
 static F chw(const F&t,int ch){F o(81*ch);for(int c=0;c<ch;c++)for(int p=0;p<81;p++)o[c*81+p]=t[p*ch+c];return o;}
 void eval(const Game&g,F&policy,float&value)const{
  F x(81*8,0);int me=g.turn;auto set=[&](int ch,int p,float v){x[p*8+ch]=v;};
  for(int k=0;k<2;k++){int p=k?1-me:me,r=g.pos[p]/9;
   set(k,(me?8-r:r)*9+g.pos[p]%9,1);
   float wl=g.walls[p]/10.f,d=dist(g,p)/30.f;for(int c=0;c<81;c++){set(4+k,c,wl);set(6+k,c,d);}}
  for(int i=0;i<64;i++){int j=(me?7-(i>>3):i>>3)*9+i%8;if(g.h[i])set(2,j,1);if(g.v[i])set(3,j,1);}
  F t=conv(x,0,3,8,96);relu(t);int i=2;
  for(int b=0;b<8;b++){F y=conv(t,i,3,96,96);relu(y);y=conv(y,i+2,3,96,96);i+=4;for(size_t z=0;z<t.size();z++)t[z]+=y[z];relu(t);}
  F p=conv(t,i,1,96,8);relu(p);policy=fc(chw(p,8),i+2);i+=4;
  F v=conv(t,i,1,96,4);relu(v);F h=fc(chw(v,4),i+2);relu(h);value=std::tanh(fc(h,i+4)[0]);}
};

struct Node;
struct Edge{int a;float l;std::unique_ptr<Node>c;};
struct Node{int n=0;double w=0;float val=0;std::vector<Edge>e;};
inline std::vector<double> improved(const Node&n){
 double ml=-1e9,sum=0,mx=0,ps=0,pq=0;
 for(auto&e:n.e)ml=std::max(ml,(double)e.l);
 for(auto&e:n.e)if(e.c&&e.c->n){double p=std::exp(e.l-ml);sum+=e.c->n;mx=std::max(mx,(double)e.c->n);ps+=p;pq+=p*e.c->w/e.c->n;}
 double vm=sum?(n.val+sum*pq/std::max(ps,1e-8))/(1+sum):n.val,lo=1e9,hi=-1e9,top=-1e9,z=0;
 std::vector<double>q,s;
 for(auto&e:n.e){q.push_back(e.c&&e.c->n?e.c->w/e.c->n:vm);lo=std::min(lo,q.back());hi=std::max(hi,q.back());}
 for(size_t i=0;i<n.e.size();i++){s.push_back(n.e[i].l+(50+mx)*.1*(q[i]-lo)/std::max(hi-lo,1e-8));top=std::max(top,s[i]);}
 for(double&v:s){v=std::exp(v-top);z+=v;}for(double&v:s)v/=z;return s;}
inline int pick(const Node&n){auto p=improved(n);double sum=0,best=-1e9;int k=0;
 for(auto&e:n.e)sum+=e.c?e.c->n:0;
 for(size_t i=0;i<p.size();i++){double s=p[i]-(n.e[i].c?n.e[i].c->n:0)/(1+sum);if(s>best){best=s;k=i;}}return k;}
inline void backup(std::vector<Node*>&path,double v){for(int i=path.size()-1;i>0;i--){v=-v;path[i]->n++;path[i]->w+=v;}path[0]->n++;}
inline void expand(Node&n,Game&g,const Net&net){F p;net.eval(g,p,n.val);for(int a:legal(g))n.e.push_back({a,p[flip(g,a)],nullptr});}
struct Leaf{Game g;std::vector<Node*>path;};
inline bool descend(Node&root,const Game&g0,int k,Leaf&out){
 out.g=g0;out.path={&root};Node*n=&root;
 for(;;){Edge&e=n->e[k];play(out.g,e.a);bool fresh=!e.c;if(fresh)e.c.reset(new Node);n=e.c.get();out.path.push_back(n);
  int w=winner(out.g);if(w!=2){backup(out.path,w<0?0:w==out.g.turn?1:-1);return false;}
  if(fresh||n->e.empty())return true;k=pick(*n);}}
// ms davomida o'ylaydi va eng yaxshi yurishni qaytaradi
inline int best_move(Game g,const Net&net,int ms,int*sims=nullptr){
 auto t0=std::chrono::steady_clock::now();Node root;expand(root,g,net);
 auto late=[&]{return std::chrono::duration_cast<std::chrono::milliseconds>(std::chrono::steady_clock::now()-t0).count()>=ms;};
 while(!(root.n>0&&late())){
  std::vector<Leaf>L;
  for(int b=0;b<8;b++){Leaf d;if(!descend(root,g,pick(root),d))continue;
   bool dup=false;for(auto&x:L)dup|=x.path.back()==d.path.back();if(dup)continue;
   for(size_t i=1;i<d.path.size();i++)d.path[i]->n++;L.push_back(std::move(d));}
  for(auto&d:L){for(size_t i=1;i<d.path.size();i++)d.path[i]->n--;expand(*d.path.back(),d.g,net);backup(d.path,d.path.back()->val);}}
 auto p=improved(root);int k=0;auto score=[&](int i){return (root.e[i].c?root.e[i].c->n:0)+p[i];};
 for(size_t i=0;i<root.e.size();i++)if(score(i)>score(k))k=i;
 if(sims)*sims=root.n;return root.e[k].a;}
}
