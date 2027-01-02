# 自分用iOSキーボード開発メモ

ベース: azooKey（MIT）/ AzooKeyKanaKanjiConverter（MIT）
フォーク: https://github.com/s0411k/azooKey

## 調査結果（2026-12-31〜2027-01-01、ソース読み取りのみ・未ビルド）

- 通常の誤入力補正（TypoCorrection.swift）は濁点・半濁点・小文字の付け忘れ中心で、デフォルト有効。
  隣接キー、フリック方向違い、文字の脱落・余分・順序入れ替わりは通常版の対象外。
- 変換エンジンには実験的な誤入力補正API（experimentalRequestTypoCorrection）があり、
  置換・脱落・転置を言語モデル（Zenzai / n-gram）で評価して候補を探す。
  ただしazooKeyアプリ本体は現状これを呼んでいない。接続が最優先の試作ポイント。
  フリック（直接かな入力）での効きと速度は未検証。
- Zenzaiはアプリ設定でオン/オフと努力量（低・中・高）を選べる。モデルはgguf形式。
  メモリ使用量とモデル個別ライセンスは要確認。
- 打鍵音はKeyboardFeedback.swiftでシステム音IDを鳴らす作り。自前音源への差し替えが入口。
  消音モードでも鳴るか、フルアクセス要否は実機検証が必要。
- 一括削除（smoothDelete、句読点まで削除）は実装済み。削除キー上フリックへの割り当ては要確認。

## 進め方

1. typo-test-cases.tsv で現状の変換結果を測る（anco evaluate / 候補一覧）。
   正しい入力を誤補正しないケースも含める。
2. 実験的補正APIをアプリの候補表示につなぐ試作。効きと速度を測る。
3. 足りないパターンはTypoCorrection.swiftにルール追加（フリック隣接・方向違い）。
4. GitHub Actions（macos）でビルドし、AltStore / SideStoreで実機へ。無料Apple IDは署名7日。
5. 打鍵音の差し替えと消音モード検証。
6. 一括削除のキー割り当て、デザイン。

## ライセンス注意

- MIT / Apache 2.0 の著作権表示とライセンス文を保持する。
- 音源・画像・辞書・AIモデルは個別ライセンスを確認する。
- きーにゃん / Simeji の非公開ソースは使わない。デザインは独自に作る。

- 2027-01-01: Actionsを有効化し、ビルド確認を開始。

## 打鍵音サンプルのライセンス
Alpacas / Holy Pandas / NovelKeys Creams / Turquoise Tealios のpress音は kbsim (Copyright (c) Thomas Lai, MIT License) のものを使用。MIT License全文は各zip同梱のLICENSE.mdのとおり。

- 2027-01-01: 打鍵音切り替え設定を追加。Actionsのrunner取得失敗のため再実行。

- 2027-01-01夜: さきちゃんの希望で同日中にビルド再実行。
- 2027-01-02朝: 前夜のrunner取得失敗（未判定）のため、打鍵音切り替え設定のビルドを再実行。
- 2027-01-02夕方: 朝もrunner取得失敗（未判定）のため、打鍵音切り替え設定のビルドをもう一度だけ再実行。
