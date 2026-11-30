import assert from 'node:assert/strict';
const project = 'demo-ufind-fotos';
const root = `http://${process.env.FIRESTORE_EMULATOR_HOST}/v1/projects/${project}/databases/(default)/documents`;
const full = (p) => `projects/${project}/databases/(default)/documents/${p}`;
function token(uid) {
  const b64 = (v) => Buffer.from(JSON.stringify(v)).toString('base64url');
  return `${b64({alg:'none',typ:'JWT'})}.${b64({sub:uid,user_id:uid,iat:Math.floor(Date.now()/1000),exp:Math.floor(Date.now()/1000)+3600,
    aud:project,iss:`https://securetoken.google.com/${project}`,email:`${uid}@aloe.ulima.edu.pe`,firebase:{sign_in_provider:'password'}})}.`;
}
const encode = (v) => v === null ? {nullValue:null} : Buffer.isBuffer(v) ? {bytesValue:v.toString('base64')} :
  typeof v === 'string' ? {stringValue:v} : typeof v === 'boolean' ? {booleanValue:v} : {doubleValue:v};
const fields = (obj) => Object.fromEntries(Object.entries(obj).map(([k,v]) => [k,encode(v)]));
function write(path, data, dates=[]) {
  return {update:{name:full(path),fields:fields(data)},
    ...(dates.length ? {updateTransforms:dates.map(fieldPath=>({fieldPath,setToServerValue:'REQUEST_TIME'}))}: {})};
}
let count = 0;
async function call(uid, url, method='GET', body, allowed=true) {
  const res = await fetch(url, {method,headers:{'Content-Type':'application/json',
    ...(uid ? {Authorization:`Bearer ${uid === 'owner' ? 'owner' : token(uid)}`} : {})},
    ...(body ? {body:JSON.stringify(body)} : {})});
  const text = await res.text();
  assert.equal(res.ok, allowed, `${uid} ${method} ${url}: ${res.status} ${text}`);
  count++;
  return text;
}
const commit = (uid,writes,allowed=true) => call(uid,`${root}:commit`,'POST',{writes},allowed);
const get = (uid,path,allowed=true) => call(uid,`${root}/${path}`,'GET',undefined,allowed);
const png = Buffer.from([137,80,78,71,13,10,26,10]);
const image = {datos:png,tipo:'image/png'};
for (const uid of ['admin','alumno','otro']) {
  await commit('owner',[write(`usuarios/${uid}`,{nombre:'Nombre prueba',correo:`${uid}@aloe.ulima.edu.pe`,carrera:'',telefono:'',foto:'',rol:uid==='admin'?'administrador':'estudiante'},['fechaRegistro'])]);
}
const publication = {nombre:'Mochila',categoria:'Otros',descripcion:'Mochila azul',ubicacion:'A',estado:'Disponible',tipo:'Encontrado',
  usuario:'Administración',contacto:'',edificio:'A',piso:'1',referencia:'',fotografia:'firestore://fotos_publicaciones/objeto',latitud:-12,longitud:-77,usuarioId:'admin'};
await commit('admin',[write('publicaciones/objeto',publication,['fecha','fechaRegistro']),write('fotos_publicaciones/objeto',image)]);
await get('alumno','fotos_publicaciones/objeto');
await get(null,'fotos_publicaciones/objeto',false);
await commit('alumno',[write('fotos_publicaciones/objeto',image)],false);
await commit('admin',[write('fotos_publicaciones/objeto',{...image,datos:Buffer.alloc(204801)})],false);
await commit('admin',[write('fotos_publicaciones/objeto',{...image,tipo:'application/pdf'})],false);
await commit('alumno',[
  {update:{name:full('usuarios/alumno'),fields:fields({foto:'firestore://fotos_perfiles/alumno'})},updateMask:{fieldPaths:['foto']}},
  write('fotos_perfiles/alumno',image)]);
await get('alumno','fotos_perfiles/alumno');
await get('otro','fotos_perfiles/alumno',false);
await get('admin','fotos_perfiles/alumno',false);
// La transacción debe poder consultar la ausencia de una solicitud propia.
const missing = await fetch(`${root}/solicitudes/alumno__objeto`, {headers:{Authorization:`Bearer ${token('alumno')}`}});
assert.equal(missing.status,404); count++;
const solicitud = {objetoId:'objeto',objetoNombre:'Mochila',usuarioId:'alumno',correo:'alumno@aloe.ulima.edu.pe',nombreSolicitante:'Nombre',telefono:'',
  descripcion:'Mi mochila azul',fotoEvidencia:'firestore://fotos_evidencias/alumno__objeto',estado:'Pendiente',motivoRechazo:'',fechaResolucion:null,notificacionLeida:false};
await commit('alumno',[write('solicitudes/alumno__objeto',solicitud,['fecha']),write('fotos_evidencias/alumno__objeto',image)]);
await get('admin','fotos_evidencias/alumno__objeto');
await get('alumno','fotos_evidencias/alumno__objeto');
await get('otro','fotos_evidencias/alumno__objeto',false);
await commit('otro',[write('fotos_evidencias/alumno__objeto',image)],false);
const update = (path,data,dates=[]) => ({...write(path,data,dates), updateMask:{fieldPaths:Object.keys(data)}});
const resolve = update('solicitudes/alumno__objeto', {estado:'Aprobada',motivoRechazo:'',notificacionLeida:false}, ['fechaResolucion']);
await commit('alumno',[resolve],false);
await commit('admin',[resolve],false);
await commit('admin',[resolve,update('publicaciones/objeto',{estado:'Reclamado'})]);
await commit('alumno',[write('fotos_evidencias/alumno__objeto',image)],false);
await commit('alumno',[update('usuarios/alumno',{rol:'administrador'})],false);
await commit('alumno',[{delete:full('fotos_perfiles/alumno')},update('usuarios/alumno',{foto:''})]);
await get('alumno','fotos_perfiles/otro',false);
await commit('admin',[write('fotos_publicaciones/objeto',image)]);
await commit('admin',[{delete:full('publicaciones/objeto')},{delete:full('fotos_publicaciones/objeto')}]);
console.log(`OK: ${count} comprobaciones de reglas de fotos.`);
