import fs from 'node:fs/promises';
import path from 'node:path';
import {fileURLToPath} from 'node:url';
import {createHash} from 'node:crypto';
const app=path.resolve(path.dirname(fileURLToPath(import.meta.url)),'..');
if(!process.argv.includes('--fixtures-only'))throw Error('Posts are authored in Admin → Flixie Picks. This legacy fixture copier requires --fixtures-only.');
const website=process.argv.slice(2).find(arg=>arg!=='--fixtures-only');
if(!website)throw Error('Usage: node scripts/sync-flixie-picks.mjs --fixtures-only /absolute/path/to/website/flixie');
const root=path.resolve(website);
const packageJson=JSON.parse(await fs.readFile(path.join(root,'package.json'),'utf8'));
if(!packageJson.dependencies?.react||!packageJson.dependencies?.vite)throw Error('Expected the existing Flixie React/Vite website');
const bytes=await fs.readFile(path.join(app,'assets/editorial/flixie_picks.json'));
const catalog=JSON.parse(bytes);
if(catalog.schemaVersion!==1||!Array.isArray(catalog.posts))throw Error('Unsupported Picks catalogue');
const assets=new Set();
const slugs=new Set();
for(const post of catalog.posts){
 if(!/^[a-z0-9]+(?:-[a-z0-9]+)*$/.test(post.slug)||slugs.has(post.slug))throw Error('Invalid/duplicate post slug');
 slugs.add(post.slug);
 for(const film of post.films){
  if(!Number.isInteger(film.movieId)||film.movieId<1||!/^[a-z0-9-]+\.jpg$/.test(film.poster))throw Error('Invalid film identity/artwork');
  assets.add(film.poster);
 }
}
await fs.mkdir(path.join(root,'src/editorial'),{recursive:true});
await fs.mkdir(path.join(root,'public/picks/posters'),{recursive:true});
await fs.writeFile(path.join(root,'src/editorial/flixie-picks.json'),bytes);
for(const asset of assets)await fs.copyFile(path.join(app,'assets/editorial/posters',asset),path.join(root,'public/picks/posters',asset));
console.log(JSON.stringify({posts:catalog.posts.length,posters:assets.size,contentSha256:createHash('sha256').update(bytes).digest('hex'),website:root}));
