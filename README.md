# NINJIN LAB 無料ミラー（v1.4）

## 1. Google側（既存の公開用Apps Scriptだけ変更）
別添 `Portal_readonly_v1.4.txt` の全内容を、公開用プロジェクトのコード.gsに貼り付け、保存。
「デプロイを管理」→鉛筆→新バージョン→デプロイ。既存の公開 /exec URL を維持します。
appsscript.json は変更不要。予定表の自動並べ替え用プロジェクトは変更しません。
公開サイトの URL の末尾に `?format=mirror&lang=jp` を付けると、公開ページと同じデータの JSON が返ります。ENはen、中文はcn。
シークレットウィンドウで確認してください。承認画面が出る場合、公開範囲（全員）を確認。

## 2. GitHub側（無料の公開リポジトリ）
1. GitHubにログインし、新規 Public リポジトリ `ninjin-lab` を作成（main ブランチ）。
2. リポジトリへこのZIPの中身を展開して登録。`site/index.html`、`site/.nojekyll`、`scripts/sync.py`、`.github/workflows/pages.yml`、`README.md` のパスを維持。Git/GitHub Desktopでの登録を推奨（隠しフォルダ `.github` も必ず登録）。
3. Settings → Secrets and variables → Actions → Variables → New repository variable。名前は `PORTAL_URL`、値は Google版の現在の `/exec` URL（パラメータなし）。これは既に公開しているURLであり、パスワードではありません。
4. Settings → Pages → Build and deployment → Source を GitHub Actions に変更。
5. Actions → Sync and publish NINJIN LAB → Run workflow（main）。初回実行が成功すると、Settings → Pages に公開先が表示されます。

## 3. 動作と制限
- GitHub Actionsは毎時17分・47分に実行予定（遅延やスキップの可能性あり）。手動同期も可能。
- 最新のGoogle版を直接読むのはGitHubのサーバーだけ。閲覧者は同じGitHub Pages内のJSONを読みます。JP/EN/中文の切り替え、折りたたみ、YouTube・Xリンク、翻訳辞書、完了順を保持。
- 同期失敗時は新しいデプロイを行わず、前回成功時の公開データを維持。更新ボタンはミラーの最新公開スナップショットを再取得するだけで、Googleへの同期を即時起動しません。
- 公開タスク・メモ・リンクはGitHub Pages上で誰でも取得可能になります。Git履歴へのデータコミットはしませんが、公開・保存されたデータの完全な回収は保証できません。秘密情報は元の公開シートに記載しないでください。
- Google版の共有設定・読み取り専用OAuthスコープは変更しません。GitHubへGoogleの認証情報を渡す必要はありません。
- GitHub Pagesの中国本土からの接続を保証するものではありません。YouTube、X、Googleの外部リンクは別途制限される場合があります。
- GitHubの公開リポジトリは60日間活動がない場合、定期実行が自動停止することがあります。停止したらActionsから再有効化して実行してください。
- Google翻訳・Apps Script・GitHub Pagesには各サービスの無料枠・利用制限があります。
