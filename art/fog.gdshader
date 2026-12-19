shader_type canvas_item;
uniform float edge;
float hash(vec2 p){return fract(sin(dot(p,vec2(12.9898,78.233)))*43758.5453);}
float cloud(vec2 p){
 vec2 a=floor(p),f=fract(p);
 f=f*f*(3.-2.*f);
 return mix(mix(hash(a),hash(a+vec2(1,0)),f.x),mix(hash(a+vec2(0,1)),hash(a+vec2(1,1)),f.x),f.y);
}
void fragment(){
 vec2 p=UV*vec2(7.,5.)+vec2(TIME*.035,0.);
 float n=.53*cloud(p)+.28*cloud(p*2.7)+.13*cloud(p*6.)+.06*cloud(p*14.);
 float cover=smoothstep(-.046,.046,UV.x-edge+.115*(n-.5));
 vec3 mist=mix(vec3(.055,.105,.2),vec3(.54,.65,.78),n*n*1.25);
 COLOR=vec4(mix(texture(TEXTURE,UV).rgb,mist,cover),1.);
}
