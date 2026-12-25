# 本番移行手順（2026-12-25）

本番Supabaseへの4つの追加migrationは適用・確認済み。テスト環境のデータを移さない。mainは既存のまま維持し、以下の準備完了後に切り替える。

1. 本番スプレッドシートの「拡張機能 → Apps Script」で、既存の自動並べ替え専用プロジェクトを開く。元のコードの控えを取ってから `google/roadmap-uuid-production.gs` の全内容でコード.gsを置換・保存。関数選択で `initializeRoadmapIds` を1回実行。H5にTask IDが表示され、各予定のH列にUUIDが付く。テスト版のIDを貼り付けない。H列を手動変更しない。予定を完全に消す際は行全体を削除する。
2. 別の既存の公開用（read-only）Apps Scriptを開く。`google/exporter-addon.gs` 記載の1行を既存doGet(e)の先頭へ追加し、同ファイルの関数全体を末尾に追加。旧処理を削除しない。既存デプロイを管理→鉛筆→新バージョン→デプロイし、既存公開URLを維持。公開URLの末尾に `?format=roadmap-v2&lang=jp` を付けたとき、JSONにtasksと各id、sourceVersionが含まれることを確認する。
3. GitHub Settings → Secrets and variables → Actions の Variables に `SUPABASE_URL` = `https://ublswuzckacjtrpapgfg.supabase.co` を追加する。既存 `PORTAL_URL` は本番URLを維持する。Secrets に `SUPABASE_SERVICE_ROLE_KEY` として本番Supabaseの legacy service_role キーを登録する。秘密キーはチャット、コード、スクリーンショット、Variablesに貼らない。SupabaseのProject Settings → API Keys で確認できる。
4. Google OAuthの一般公開状態を確認。管理者は本人のGoogle認証アカウントを確認の上で付与。GA4は未設定のため無効のまま。
5. stagingのActionsで production-preflight が成功したら、mainに反映。実際の公開ページでゲスト閲覧・Google認証・いいね・コメント・画像アップロード・同期を最終確認する。失敗した場合は前回成功した公開サイトを維持する。
