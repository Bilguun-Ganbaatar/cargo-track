import assert from 'node:assert/strict';
const project='demo-cargotrack';
if (process.env.FIREBASE_AUTH_EMULATOR_HOST!=='127.0.0.1:9198'||process.env.FIRESTORE_EMULATOR_HOST!=='127.0.0.1:8188') throw Error('Run via bash cargo.sh demo or rules');
const url='http://127.0.0.1:8188/v1/projects/'+project+'/databases/(default)/documents';
async function send(path,body,token,expected=200){
  const r=await fetch(path,{method:'POST',headers:{'Content-Type':'application/json',...(token?{Authorization:'Bearer '+token}:{})},body:JSON.stringify(body)});
  const result=await r.json();
  assert.equal(r.status,expected, result.error?.message||path);
  return result;
}
const signup=phone=>send('http://127.0.0.1:9198/identitytoolkit.googleapis.com/v1/accounts:signUp?key=demo',{email:phone+'@cargo.example.com',password:'Cargo!26',returnSecureToken:true});
const fields=obj=>Object.fromEntries(Object.entries(obj).map(([k,v])=>[k,typeof v==='number'?{integerValue:String(v)}:{stringValue:v}]));
const doc=path=>'projects/'+project+'/databases/(default)/documents/'+path;
const put=(path,obj)=>({update:{name:doc(path),fields:fields(obj)}});
const commit=(token,writes,status)=>send(url+':commit',{writes},token,status);
const admin=await signup('99000001');
await commit('owner',[put('accounts/'+admin.localId,{name:'Админ',phone:'99000001',role:'admin'})]);
console.log('Local admin ready');
if(process.argv[2]==='check'){
 const a=await signup('88000001'), b=await signup('88000002');
 const profile=(user,phone,role)=>put('accounts/'+user.localId,{phone,role,name:'Test'});
 await commit(a.idToken,[profile(a,'88000001','admin')],403);
 await commit(a.idToken,[profile(a,'88000002','customer')],403);
 await commit(a.idToken,[profile(a,'88000001','customer')]);
 await commit(b.idToken,[profile(b,'88000002','customer')]);
 const id='a'.repeat(20), path='cargos/'+id, code='CN123456';
 const payload={code,owner:a.localId,description:'Books',status:0};
 const create={...put(path,payload),updateTransforms:[{fieldPath:'created',setToServerValue:'REQUEST_TIME'}]};
 await commit(a.idToken,[create],403);
 await commit(a.idToken,[create,put('tracks/'+code,{id})]);
 const load=async (user,status)=>{
  const r=await fetch(url+'/'+path,{headers:{Authorization:'Bearer '+user.idToken}});
  assert.equal(r.status,status);
  return r.json();
 };
 await load(b,403); await load(admin,200);
 const query=(token,owner,expected)=>send(url+':runQuery',{structuredQuery:{
   from:[{collectionId:'cargos'}],
   ...(owner?{where:{fieldFilter:{field:{fieldPath:'owner'},op:'EQUAL',value:{stringValue:owner}}}}:{})
 }},token,expected);
 await query(admin.idToken,null,200);
 await query(a.idToken,a.localId,200);
 await query(a.idToken,null,403);
 await commit(a.idToken,[profile(a,'88000001','admin')],403);
 await commit(b.idToken,[put('tracks/'+code,{id:'b'.repeat(20)})],403);
 const item=await load(a,200);
 const change=obj=>({update:{name:doc(path),fields:{...item.fields,...fields(obj)}}});
 await commit(a.idToken,[change({status:1})],403);
 await commit(b.idToken,[change({description:'Bad'})],403);
 await commit(admin.idToken,[change({description:'Bad'})],403);
 await commit(a.idToken,[change({description:'Shoes'})]);
 const drop=c=>({delete:doc('tracks/'+c)});
 await commit(a.idToken,[drop(code)],403);
 await commit(a.idToken,[drop(code),put('tracks/CN888888',{id}),change({code:'CN888888'})]);
 await commit(a.idToken,[drop('CN888888'),{delete:doc(path)}]);
 await commit(a.idToken,[create,put('tracks/'+code,{id})]);
 const step=(status,key)=>({update:{name:doc(path),fields:fields({status})},updateMask:{fieldPaths:['status']},updateTransforms:[{fieldPath:key,setToServerValue:'REQUEST_TIME'}]});
 const weight=(kg,price)=>({update:{name:doc(path),fields:{weight:{doubleValue:kg},price:{integerValue:String(price)}}},updateMask:{fieldPaths:['weight','price']}});
 const act=(write,status=200)=>commit(admin.idToken,[write],status);
 await act(weight(2,5400),403);
 await act(step(2,'transit'),403);
 await act(step(1,'arrived'),403);
 await commit(a.idToken,[step(1,'warehouse')],403);
 await act(step(1,'warehouse'));
 await act(step(2,'transit'),403);
 await commit(a.idToken,[drop(code),{delete:doc(path)}],403);
 await act(weight(0,3000),403);
 await act(weight(1001,2702700),403);
 await act(weight(2.5,3000),403);
 await act(weight(0.5,3000));
 await act(weight(1.234,3332));
 await act(weight(2.5,6750));
 await act(step(2,'transit'));
 await act(weight(3,8100),403);
 await act(step(1,'warehouse'),403);
 await act(step(3,'arrived'));
 await act(step(4,'delivered'));
 await act(step(5,'closed'),403);
 const finished=(await load(a,200)).fields;
 for(const field of ['created','warehouse','transit','arrived','delivered']) assert.ok(finished[field].timestampValue);
 assert.equal(finished.price.integerValue,'6750');
 console.log('Rules checks passed');
}
