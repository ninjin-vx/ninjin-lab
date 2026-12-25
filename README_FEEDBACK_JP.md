# NINJIN LAB 予定表フィードバック — ステージング

このブランチへのpushではCIのみ実行し、Pages公開およびSupabase同期はmainでだけ実行します。本番へマージしないでください（以下の準備と実機テストが完了するまで）。

- `site/index.html`: 予定表のみ、JP/EN/中文、Googleログイン、いいね・コメント・返信・編集・削除、優先度・人気順。既存Supabase公開RPCを使用。公開キーのみ収録。メールOTP・GA4は設定完了まで無効。
- `scripts/sync.py`: UUID、3言語の同一原データ指紋、重複・欠落・空データを検証。不一致時は同期・配信停止。`--dry-run` はDBにもPagesにも書きません。通常同期はGitHub Actionsの秘密情報必須。
- `google/exporter-addon.gs`: 既存read-onlyポータルに追加する候補。`doGet`先頭に記載の分岐を追加。テストコピーで確認後、本番のポータルと固定ID管理を別途更新する必要があります。
- `tests/feedback-rollback.sql`: 空のテスト用タスクレジストリ専用のロールバック試験。実ユーザー、実タスクには使用しない。ほかのテストはCIで自動実行。

## 本番反映前の残作業
1. テスト用ポータルのv2出力を構成し、dry-runで確認。本番シートのUUIDはテストコピーと別に発行する。
2. ブラウザでGoogle認証と実際のいいね・コメントを確認するための別のテスト公開環境を用意する。本番Pagesにはテストデータを置かない。
3. 一般公開のOAuth設定、メールOTPを使う場合は独自SMTP・認証コードテンプレート・レート制限、管理者UUID、アクセス解析の同意設定を確認する。GA4は測定ID未設定。
4. 本番同期の認証情報をActions Secretsに安全に配置し、切り替え時に明示的に承認する。サービスロールキーはコード・HTMLへ記載しない。

## ローカルテスト
python3 scripts/make_demo.py /tmp/ninjin-demo.html
node tests/ui-test.cjs /tmp/ninjin-demo.html
python3 tests/sync-test.py

## 初回ユーザー名設定
本番反映前に管理者が `supabase/ninjin_explicit_username.sql` を本番Supabaseへ適用する必要があります（テスト環境には適用済み）。この変更は仮名の利用者に初回設定を要求し、設定済みの名前・過去の投稿は維持します。未設定でのいいね・投稿はDB側でも拒否します。`tests/nickname-rollback.sql` はテスト環境専用で、一時的なユーザーと予定を使いロールバックします。

ユーザー名は初回確定後に変更不可です。本番反映時は上記のSQLに続いて `supabase/ninjin_lock_username.sql` を適用してください。登録時に変更不可であることを表示し、確定前に確認を行います。DB更新条件でも二重設定を防止します。

## コメント削除表示
本番反映時はユーザー名のSQLに続いて `supabase/ninjin_comment_tombstones.sql` を適用してください。削除済み本文・投稿者名は公開RPCで返さず、元の位置に削除済み表示を残します。返信は保持し、削除済みコメントは件数に含めません。`tests/comment-tombstones-rollback.sql` はテスト環境専用です。

## プロフィール画像
本番反映時は `supabase/ninjin_public_avatars.sql` を最後に適用してください。公開プロフィール画像専用バケット（1アカウント1ファイル、WebP、最大32KiB、128×128へのクライアント縮小）を作成します。別アカウントのファイルは変更不可。公開画像URLには認証IDではなくランダムな画像キーを使用。削除済みコメントは画像・名前・本文を返しません。`tests/avatar-rollback.sql` はテスト専用のアクセス判定試験。実ブラウザの画像アップロード・上書き・削除は別途確認が必要です。
