// Add to the existing READ-ONLY portal project (v1.5.1 helpers).
// In its existing doGet(e), insert this at the very beginning:
// if (e && e.parameter && e.parameter.format === 'roadmap-v2') return roadmapV2Response_(e.parameter.lang);
// Do not expose any spreadsheet write function in the public portal.
function roadmapV2Response_(lang) {
  if (!['jp','en','cn'].includes(lang)) throw new Error('Invalid language');
  const ss=Sheets.Spreadsheets.get(PORTAL_SHEET_ID,{
    ranges:["'TODO・予定'!A6:H","'Translation Dictionary'!A2:D"],
    fields:'sheets(properties/title,data(rowData(values(formattedValue,hyperlink,textFormatRuns/format/link/uri,userEnteredFormat/textFormat/link/uri))))'
  });
  const rows=portalRead_(ss,'TODO・予定',6,8,Number.MAX_SAFE_INTEGER);
  const dictionary=portalRead_(ss,'Translation Dictionary',2,4,1000).map(r=>r.v);
  const sourceVersion=portalHash_(JSON.stringify([rows,dictionary]));
  const ctx=portalContext_(lang,dictionary);
  const idx={jp:0,en:1,cn:2}[lang],seen=new Set();
  const lookup=(arr,v)=>{const hit=arr.find(x=>x[0]===v);return portalDictionaryValue_(ctx,v)||(hit?hit[idx]:portalTranslate_(ctx,v));};
  const tasks=rows.flatMap(r=>{
    const c=r.v;if(!c[2].trim()){if(c[7].trim())throw new Error('Orphan task ID');return [];}
    const id=c[7].trim().toLowerCase();
    if(!/^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/.test(id)||seen.has(id))throw new Error('Missing/duplicate task ID');
    seen.add(id);
    const rank=PORTAL_STATUS.findIndex(s=>s[0]===c[0]);
    return [{id,rank:rank<0?1:rank,status:lookup(PORTAL_STATUS,c[0]||'予定'),category:lookup(PORTAL_TASK_CATS,c[1]),title:portalTranslate_(ctx,c[2]),notes:portalTranslate_(ctx,c[3]),links:portalLinks_(r,4)}];
  }).sort((a,b)=>a.rank-b.rank);
  return ContentService.createTextOutput(JSON.stringify({tasks,sourceVersion,partial:ctx.partial,updatedAt:Utilities.formatDate(new Date(),'Asia/Tokyo','yyyy-MM-dd HH:mm')})).setMimeType(ContentService.MimeType.JSON);
}
