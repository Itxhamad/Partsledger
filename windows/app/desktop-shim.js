/* Lets the app use native Windows open/save dialogs and real file writes when running inside the desktop (Electron) version.
   In a normal browser window.shopFS does not exist, so this file does nothing. */
(function(){if(!window.shopFS)return;
var mk=function(p){return{kind:'file',name:p.split(/[\\/]/).pop(),path:p,
 createWritable:async function(){var b='';return{write:async function(t){b+=t},close:async function(){await shopFS.write(p,b)}}},
 getFile:async function(){var t=await shopFS.read(p),n=this.name;return{name:n,text:async function(){return t}}},
 requestPermission:async function(){return'granted'},queryPermission:async function(){return'granted'}}};
window.showSaveFilePicker=async function(){var p=await shopFS.pickSave();if(!p)throw new DOMException('Cancelled','AbortError');return mk(p)};
window.showOpenFilePicker=async function(){var p=await shopFS.pickOpen();if(!p)throw new DOMException('Cancelled','AbortError');return[mk(p)]};
})();
