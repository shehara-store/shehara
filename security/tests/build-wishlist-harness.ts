// Run with bun. Only creates temporary test output, never contacts Cloud.
const auth = `import React from 'react';
const Context=React.createContext({user:null});
export function useAuth(){return React.useContext(Context)}
export function TestAuth({children}){const [owner,setOwner]=React.useState('A');window.switchTestOwner=setOwner;window.testOwner=owner;return React.createElement(Context.Provider,{value:{user:owner?{id:owner}:null}},children)}`;
const sdk = `window.pendingWishlist=[];
export const supabase={auth:{getUser:async()=>({data:{user:{id:window.testOwner}},error:null})},from:()=>({
select:()=>({eq:(_,id)=>new Promise(resolve=>window.pendingWishlist.push({id,resolve}))}),
upsert:async()=>({error:null}),delete:()=>({eq:()=>({eq:async()=>({error:null})})})})};
window.releaseWishlist=(id,product)=>{const request=window.pendingWishlist.find(r=>r.id===id);if(!request)throw new Error('no pending request');window.pendingWishlist=window.pendingWishlist.filter(r=>r!==request);request.resolve({data:[{product_id:product}],error:null})};`;
const result = await Bun.build({ entrypoints: ['security/tests/wishlist-harness.tsx'], target: 'browser',
  outdir: '/tmp/shehara-wishlist-test', plugins: [{ name:'isolated-auth-sdk', setup(build) {
    build.onResolve({ filter:/^@\/lib\/auth-context$/ }, () => ({path:'auth',namespace:'fake'}));
    build.onResolve({ filter:/^@\/integrations\/supabase\/client$/ }, () => ({path:'sdk',namespace:'fake'}));
    build.onLoad({filter:/.*/,namespace:'fake'}, args => ({contents:args.path==='auth'?auth:sdk,loader:'js',resolveDir:process.cwd()}));
  }}] });
if (!result.success) throw new Error(result.logs.map(String).join('\n'));
console.log('Isolated wishlist harness bundled');
