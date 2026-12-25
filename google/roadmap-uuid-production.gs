/** @OnlyCurrentDoc */
// NINJIN LAB 本番・自動並べ替え + 固定 Task ID
// 非公開の、予定表に紐づく「予定表・自動並べ替え」プロジェクト専用。
// 公開用ポータルには追加しないでください。
// 保存後、initializeRoadmapIds を手動実行してください。
const ROADMAP_PRODUCTION_ID = "1BDBymQXn9fyBWoD34J8k2bsa1CWYAkhMmOEGW-jyXT0";
const ROADMAP_TAB = "TODO・予定";
const ROADMAP_START = 6;
const ROADMAP_ID_COL = 8;
const ROADMAP_ID_HEADER = "Task ID";
const ROADMAP_ORDER = Object.freeze({"進行中":0,"予定":1,"保留":2,"完了":3});
const ROADMAP_UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

function initializeRoadmapIds() {
  const book=SpreadsheetApp.getActiveSpreadsheet();
  if(book.getId()!==ROADMAP_PRODUCTION_ID)throw new Error("本番予定表専用です");
  const sheet=book.getSheetByName(ROADMAP_TAB);
  if (!sheet) throw new Error("予定表が見つかりません");
  withRoadmapLock_(() => {
    const count=ensureRoadmapIds_(sheet,true);
    book.toast("固定IDを "+count+" 件追加しました","NINJIN LAB");
  });
}

function onEdit(e) {
  if (!e || !e.range) return;
  if(e.source?.getId()!==ROADMAP_PRODUCTION_ID)return;
  const sheet=e.range.getSheet();
  const row=e.range.getRow(), col=e.range.getColumn();
  if (sheet.getName()!==ROADMAP_TAB || e.range.getLastRow()<ROADMAP_START || col>ROADMAP_ID_COL) return;
  try {
    withRoadmapLock_(() => {
      const header=String(sheet.getRange(ROADMAP_START-1,ROADMAP_ID_COL).getValue()).trim();
      if (header!==ROADMAP_ID_HEADER) throw new Error("先に initializeRoadmapIds を実行してください");
      ensureRoadmapIds_(sheet,false);
      if (row<ROADMAP_START || col!==1 || e.range.getNumRows()!==1 || e.range.getNumColumns()!==1) return;
      const status=e.value;
      if (!Object.prototype.hasOwnProperty.call(ROADMAP_ORDER,status)) return;
      if (String(sheet.getRange(row,1).getValue())!==status) return;
      const last=sheet.getLastRow();
      if(last<ROADMAP_START)return;
      const values=sheet.getRange(ROADMAP_START,1,last-ROADMAP_START+1,7).getValues();
      let destination=ROADMAP_START;
      values.forEach((v,i)=>{
        const r=i+ROADMAP_START;
        if(r===row || !v.some(cell=>cell!==""))return;
        const rank=ROADMAP_ORDER[v[0]]??1;
        if(rank<=ROADMAP_ORDER[status]) destination=r+1;
      });
      if(destination===row || destination===row+1)return;
      if(destination>sheet.getMaxRows())sheet.insertRowAfter(sheet.getMaxRows());
      sheet.moveRows(sheet.getRange(row,1),destination);
    });
  } catch(err) {
    e.source?.toast(String(err.message||err),"予定表の固定IDを確認",10);
    throw err;
  }
}

function withRoadmapLock_(fn) {
  const lock=LockService.getDocumentLock();
  if(!lock || !lock.tryLock(5000))throw new Error("別の更新が実行中です。再度編集してください");
  try {return fn();} finally{lock.releaseLock();}
}

function ensureRoadmapIds_(sheet, initialize) {
  const headerCell=sheet.getRange(ROADMAP_START-1,ROADMAP_ID_COL);
  const header=String(headerCell.getValue()).trim();
  if(headerCell.getFormula() || (header!==ROADMAP_ID_HEADER && !(initialize && header==="")))
    throw new Error("H5が固定ID用の空欄ではありません");
  const last=sheet.getLastRow();
  if(last<ROADMAP_START){if(initialize)headerCell.setValue(ROADMAP_ID_HEADER);return 0;}
  const n=last-ROADMAP_START+1;
  const rows=sheet.getRange(ROADMAP_START,1,n,ROADMAP_ID_COL).getValues();
  const ids=sheet.getRange(ROADMAP_START,ROADMAP_ID_COL,n,1);
  const formulas=ids.getFormulas(), seen=new Set();
  const result=[];
  let count=0;
  for(let i=0;i<n;i++){
    const title=String(rows[i][2]??"").trim(), raw=String(rows[i][7]??"");
    const id=raw.trim().toLowerCase();
    if(formulas[i][0] || (raw!=="" && (!ROADMAP_UUID.test(raw) || seen.has(id))))
      throw new Error("H"+(ROADMAP_START+i)+" のIDが不正または重複しています");
    if(id && !title)throw new Error("H"+(ROADMAP_START+i)+" にIDだけ残っています。予定を復元するか、削除する場合は行全体を削除してください");
    if(id)seen.add(id);
    result.push([raw]);
  }
  for(let i=0;i<n;i++){
    if(String(rows[i][2]??"").trim() && !result[i][0]){
      let id; do {id=Utilities.getUuid().toLowerCase();} while(seen.has(id));
      seen.add(id);result[i][0]=id;count++;
    }
  }
  if(initialize && header==="")headerCell.setValue(ROADMAP_ID_HEADER);
  if(count)ids.setValues(result);
  return count;
}
