import fs from 'node:fs';import path from 'node:path';
import {root,config,checked} from './runtime.mjs';
import {ensureDependencies} from './dependencies.mjs';
if(process.platform!=='win32')throw Error('Windows only.');
try{
 if(!fs.existsSync(config)){
  console.log('First launch: setting up Video Studio automatically.');
  ensureDependencies({forcePortable:process.env.STUDIO_FORCE_PORTABLE==='1'});
  checked(process.execPath,[path.join(root,'windows','setup.mjs')],{cwd:root});
 }
 if(process.env.STUDIO_SETUP_ONLY!=='1')checked(process.execPath,[path.join(root,'windows','start.mjs')],{cwd:root});
}catch(e){console.error('Setup stopped: '+e.message);process.exitCode=1;}
