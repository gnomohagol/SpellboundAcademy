shader_type canvas_item;
uniform vec2 lights[10];
uniform int known;
uniform vec2 traveller;
float hash(vec2 p){return fract(sin(dot(p,vec2(12.9898,78.233)))*43758.5453);}
float cloud(vec2 p){
 vec2 a=floor(p),f=fract(p); f=f*f*(3.-2.*f);
 return mix(mix(hash(a),hash(a+vec2(1,0)),f.x),mix(hash(a+vec2(0,1)),hash(a+vec2(1,1)),f.x),f.y);
}
void fragment(){
 vec2 pos=UV*vec2(1672.,941.);
 vec2 p=pos/145.+vec2(TIME*.053,-TIME*.024);
 float n=.5*cloud(p)+.31*cloud(p*2.7)+.19*cloud(p*6.);
 float d=distance(pos,traveller)+65.;
 for(int i=0;i<10;i++){
  if(i>=known) break;
  vec2 a=lights[i];
  d=min(d,distance(pos,a));
  if(i>0){
   vec2 v=lights[i-1]-a;
   d=min(d,55.+distance(pos,a+v*clamp(dot(pos-a,v)/dot(v,v),0.,1.)));
  }
 }
 float alpha=smoothstep(120.,320.,d+(n-.5)*122.);
 vec3 fog=mix(vec3(.045,.076,.165),vec3(.39,.54,.67),n*n*1.35);
 COLOR=vec4(fog,alpha*.94);
}
