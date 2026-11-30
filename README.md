# Avalon — 阿瓦隆

繁體中文 Flutter 阿瓦隆 App，5～10 人，三種玩法：

- **一機遊玩**：大家在現場討論，傳遞手機秘密查看身分及執行任務；組隊投票以公開表格一次登記每位玩家的贊成／反對。
- **多機遊玩**：每人用自己的手機加入同一個房間。身分、投票和任務牌只出現在自己的手機上，由伺服器（Firebase Cloud Functions）裁決，任何手機都讀不到別人的秘密。人數不夠時，房主可以把電腦排進空位；有人斷線時，電腦會暫時代打。
- **跟電腦遊玩（測試中）**：你坐在 1 號位，其餘 4～9 位為電腦，在本機完成整場對局，不需連線或開啟麥克風。

多機模式提供房間即時語音（自建 WebRTC，跨網路時可搭配自架 TURN）；一機模式不啟動語音或要求麥克風權限。電腦玩家的台詞可以用錄好的聲音念出來（見「電腦玩家語音」）。

三種玩法共用同一個橫向遊戲桌面與動畫。首頁的「遊戲規則・新手教學」與牌桌標題列的「？」可隨時開啟規則說明（遊戲目標、一輪流程、人數表、角色、三個擴充、新手技巧與 App 操作）。

## 單人練習（原型）

不想讀程式可先看 [電腦玩家的中文決策規則](docs/solo_bot_rules.md)，包含實際判斷門檻、出牌優先順序、擴充與目前全部發言模板。

首頁選「跟電腦遊玩（測試中）」，設定總人數、角色、擴充與電腦難度後開始。沿用本機規則引擎；電腦會自行組隊、投票、執行任務、查驗、用劍與刺殺。投票和遠征結果由玩家按繼續，保留觀看動畫與推理的時間。支援湖中女神、兩種蘭斯洛特與王者之劍，也能關閉依序發言。

- 電腦僅取得自己的角色、開局可見席位、公開歷史與本人私人情報。只記得自己出過的牌，以及本人使用王者之劍看到的原始牌；其他玩家的查驗結果不會直接傳給決策引擎。公開宣稱與已驗證的私人事實分開保存。
- 決策以懷疑評分、對邪惡席位所有可能組合的排除推理、投票紀錄、隊伍風險、比分與連續否決次數為依據。這些評分不是校正過的機率。
- 角色扮演：梅林會偽裝成一般忠臣投票與選隊，派西維爾跟隨他信任的候選人，莫甘娜前期裝成梅林，莫德雷德較敢出頭；壞人知道哪位同伴是邪惡蘭斯洛特，換邊後只把他排除。
- **難度**（設定畫面標題旁選擇，套用所有電腦）：新手、一般、高手，改變推理比重、看投票紀錄的份量、演戲程度、隨機性、嫌疑門檻及刺客找梅林的方式。只有高手會把湖中女神的結果和其他紀錄互相核對，並記住你過去幾局的習慣。難度只改變運用情報的方式，不給額外情報。
- **風格**：每局每位電腦隨機分到謹慎、衝動、跟票、邏輯、演技或激進其中一種，影響贊成門檻、跟隨隊長、藏牌、栽贓與偽裝等偏好；結算揭曉身分時顯示在名字後方。
- 電腦輪到發言時顯示字幕，依句子長短停留 7～14 秒，亦可按「下一位電腦」。電腦會依公開紀錄點名可疑的人、附和或替人辯護，被問到時先回答。
- 輪到你時，按「我要發言」自由打字（計時暫停；電腦從文字找座位號碼或暱稱與關鍵字，送出前會顯示電腦會怎麼理解），最後再表態支持或換人。點標題右側對話圖示回顧公開發言；湖中女神的宣稱可能是謊言。
- 電腦的台詞有錄好聲音時會念出來，沒有的只顯示文字（見「電腦玩家語音」）。沒有語音辨識：電腦只讀你打的字，聽不懂口頭發言。單人模式不建立 WebRTC 連線。
- **複盤**：結算畫面的「複盤」按鈕可回看整局。「你的表現」列出投票判斷正確率、當隊長帶的隊伍、點名命中率、電腦最後對你的懷疑程度；每次遠征列出提案、全員角色、每張票與電腦投票的原因（可疑的投票會標出 ⚠）、每句發言與出處，以及每個人實際出的牌。發言出處如「台詞 G04」對應 `docs/bot_dialogue_natural.txt` 的那一行，點一下會顯示修改位置。
- **固定的電腦玩家**：電腦是九位有名字和固定風格的人物（老陳、小魚、佩佩、阿哲、米亞、阿凱、蓉蓉、大衛、小虎），每局挑出需要的人數，角色每局重抽。在設定畫面點名字可看介紹與你們的對戰紀錄。
- **復盤匯出**：復盤畫面左下角有「分享整局」（用手機的分享選單存成 .txt，或傳到其他 App）和「複製文字」。內容包含身分、每次提案的發言與來源、每一票和電腦的投票理由、出牌、女神與王者之劍，以及刺殺結果；對局紀錄裡的舊局也能匯出。
- **跳身分**：派西維爾在最後關頭會跳出來指認莫甘娜，莫甘娜會反跳，梅林偶爾假裝派西維爾；其他人依紀錄決定信誰，刺客也會從中推理。你也可以打「我是派西維爾，3號是莫甘娜」。
- **引用紀錄的發言**：電腦會用實際發生的事解釋自己的票，例如隊長逐一說明選人理由、「這隊有 3 號，第 2 次出失敗牌時他在隊上」、「第 2 次那隊我投了贊成，那一票我看走眼了」；被點名時會說明當時隊上還有誰。
- **對局紀錄與記憶**：每局結束自動存在本機（最多 40 局），設定畫面的時鐘圖示可開啟「對局紀錄」重看任何一局的複盤，也能逐局或全部刪除。同桌的電腦記得打完的局，下一局開場可能提起（「上一局你是壞人，我還讓你出了任務」）；記憶只來自已公開身分的舊局，只影響台詞，不影響電腦的判斷。
- 閱讀討論紀錄、筆記、規則、離開確認及 App 切到背景時暫停電腦自動操作與發言倒數。進行中的對局不保存進度；結束後可用相同配置重新發牌。

`test/solo_session_test.dart` 在虛擬時間下跑 674 場完整對局，涵蓋 5～10 人與可用擴充組合；另驗證基本推理、私密資訊遮蔽、模板發言與介面操作。

`test/bot_selfplay_test.dart` 讓電腦自己對打（每種難度、5／7／10 人各 300 局，固定亂數種子），檢查勝率範圍、刺客命中率、提案次數與各種送分行為，並印出統計。一般難度目前正義勝率約 43%／46%／49%（5／7／10 人，2026-11-17）。調整策略後請看這份數字；實際手感仍需真人試玩確認。

## 啟動

已包含 Android、iOS、Web 啟動專案。建議使用 Flutter 3.50 或更新的相容版本。

```sh
flutter pub get
flutter run
```

iOS 需在 macOS 使用 Xcode 建置。

## 遊戲音效

首頁右上與牌桌返回鍵旁的喇叭圖示可設定音效開關與音量，會記住本機偏好。
音效與多人語音分開控制。發牌、翻牌、洗牌、組隊落子、秘密蓋牌、公開投票結果、
遠征出發／結果、過麥／最後五秒、刺殺、陣營勝利、擴充角色與筆記翻頁各有短提示。
秘密角色與選擇都使用中性聲音，通過／否決與成功／失敗只在公開動畫揭曉後播放。

音效會在退到背景、關閉音效或離開牌桌時停止；最多三個短音效同播，沒有循環背景音樂。
Android 原生 SoundPool 不請求音訊焦點；iOS AVAudioPlayer 不改動 WebRTC 音訊工作階段。
原生程式碼已更新，手機需重新編譯安裝，不能僅 hot reload；Web 支援瀏覽器播放，首次自動音效可能須先點擊畫面。
素材來源、對照表與重建方式見 `assets/audio/README.md`；`素材/音效` 的同名 MP3 會優先匯入，
其他環節使用原創合成音。原始 MP3 會保留，App 使用標準化的短版 WAV。

## 遊玩流程

1. 首頁選擇「一機遊玩」或「多機遊玩」。
   - 一機：選擇 5～10 人並修改暱稱，直接開始。
   - 多機：輸入暱稱後建立房間，把 6 位數房號告訴其他人；其他人輸入房號加入。由房主設定角色並開始。
2. 配置角色；梅林與刺客固定加入，派西維爾、莫甘娜、莫德雷德、奧伯倫可選。其餘名額自動補忠臣與爪牙。調整人數時自動換成該人數的預設角色（依多數公開配置表：5～6 人：派西維爾、莫甘娜；7～9 人：再加莫德雷德；10 人：再加奧伯倫），之後可自行修改；多機由房主的手機在有人進出大廳時套用。預設不會自動開啟擴充。開啟蘭斯洛特時，邪惡蘭斯洛特要佔一個壞人名額，會自動先拿掉奧伯倫、再拿掉莫德雷德；關掉時，若角色沒被手動改過，會換回原本的預設。
3. 秘密查看身分與情報（一機：依序傳遞手機；多機：各自在手機上看）。
4. 隨機決定首任隊長，隊長組隊後全員投票。一機模式在公開投票表逐人登記，可先按「全員贊成／反對」再調整個別票型；確認後一次送出。多機模式仍各自秘密投票，收齊後公布。過半贊成才通過，平票否決。
5. 任務隊員秘密出成功或失敗。正義玩家只能出成功，邪惡玩家可自由選擇。只公布總票數。
6. 正義三次任務成功後進入刺殺；刺客命中梅林則邪惡勝，否則正義勝。三次任務失敗或連續五次組隊遭否決，邪惡直接獲勝。

## 玩家筆記本

筆記本提供多機與單人練習模式。在遊戲桌面標題右側點書本按鈕可開啟橫向羊皮紙筆記本，關閉後繼續原本對局；一機模式不顯示筆記本入口。

- 左頁每頁三位玩家，支援 5～10 人翻頁、文字筆記及手動 `Good`／`Evil` 標記；善惡只能擇一，再按一次可取消。點筆記內容或鉛筆即可編輯。
- 右側 1～5 頁籤切換遠征，右頁顯示已公開的隊伍、結果，以及可自行編輯的本輪筆記。點投票圖示可查看該次遠征的所有提案，包含否決的提案、隊長、隊伍、每人贊成／反對與結果。只有全員投完後才加入紀錄。
- 本人的角色、陣營、任務目標及開局可見情報會自動存入本機，不必先打開筆記本；左頁證件圖示可查看「我的開局情報」。不會讀取其他人的秘密角色，也不會在結算後以公開身分改寫原始情報。
- 開局情報也會自動寫進各玩家頁：梅林看到的壞人、壞人看到的同伴（含邪惡蘭斯洛特）標上 `Evil` 與備註；派西維爾的梅林候選人只加備註、不標善惡；自己的頁面註明角色。每局只寫一次，只填空白的備註與標記，不覆蓋手寫內容；清空筆記後會重新寫入。
- 每則手寫筆記最多 1,000 字，明確按「儲存」後寫入手機；取消編輯會保留原內容。清空本局筆記只清除文字與手動標記，會保留自動保存的開局情報和投票歷史。
- 私人筆記及開局情報不傳送 Firebase。公開提案由伺服器保存，手機自動備份至個人筆記本。以房間 UUID、玩家 UID 及局數區隔，同一支手機重新加入同一局可讀回；新一局使用新筆記。
- 多機語音在開關筆記本時保持連線，書頁上方保留語音操作。首次更新需要重新編譯安裝，才能載入新增的本機儲存套件。

七人以上第四次任務需兩張失敗票才會失敗。每次否決或完成任務後由下一位玩家擔任隊長；任務獲准執行時重設連續否決次數。多機模式中，投票結果與任務結果的「繼續」由隊長按（房主也可代按）。

## 發言流程（房規選項）

- 一機模式不建立語音或筆記本，預設維持自由討論；可在設定畫面右上方的計時器圖示開啟發言倒數，供現場玩家參考。
- 新版 App 建立的多機房間預設依序發言，每人 45 秒。房主可於開局前設定 30～90 秒、選隊時是否自由發言，以及投票前是否增加 60 秒自由討論。
- 選隊後從隊長下一家開始，依座位順序發言，隊長最後總結。當前玩家可提前過麥；逾時自動換人，最後自動進入投票。當前玩家高亮，倒數最後 5 秒改成紅色，輪到自己時有短提示音。
- 多機依伺服器時間和發言版本同步；重複／過期過麥不會跳過下一位。至少一支手機保持 App 運行時負責送出逾時操作，房主不在線時其他玩家也能接手。開啟筆記本不會停止倒數。
- 啟用依序發言時，僅當前發言者可開麥；關閉選隊自由討論時僅隊長可開麥。自由討論期間全員可開麥，身分／投票／任務秘密操作期間全員靜音。失去發言權會停止收音，恢復權限後仍須本人按開麥；其他手機也會停止播放沒有發言權的音軌。
- 更新後端需部署 `createRoom`、`joinRoom`、`startGame`、`move`、`setDiscussion`、`serverTime`。舊版建立的房間維持原流程；開啟依序發言前，所有玩家需更新 App 並重新加入。新版發言房間會拒絕不支援的舊版 App，避免收到無法識別的階段。

## 擴充規則（開局前選擇）

一機設定畫面與多機房間大廳左下方的「擴充規則」可加入下列擴充，多機由房主設定：

設定以三張並排卡片顯示所有開關，不需捲動；詳細說明從各卡片的「規則說明」開啟。
啟用蘭斯洛特後，角色配置會顯示正義與邪惡蘭斯洛特，兩位皆固定勾選；停用擴充才移除。
角色翻牌情報依本局配置顯示，不提示未使用的莫德雷德、莫甘娜或奧伯倫。

- **湖中女神**：開局交給第一位隊長右手邊的玩家。第 2、3、4 次任務結束後（遊戲未結束時），持有者查驗一名玩家的陣營（只看陣營，不看角色），結果只有持有者看得到；被查驗者接手湖中女神，持有過的人不能被查驗。建議 7 人以上。
- **蘭斯洛特**（7 人以上才能使用）：正義與邪惡蘭斯洛特各占一個正義、邪惡名額；兩人互不認識。其他壞人知道誰是邪惡蘭斯洛特（身分畫面會標示），但他看不到其他壞人；梅林看得到他是壞人，但分不出他是蘭斯洛特。
  - 變體一：7 張轉換牌（5 張不變、2 張轉換）洗勻，第 3 次任務起每次任務開始前翻 1 張；翻到「轉換陣營」時兩位蘭斯洛特暗中交換陣營，出牌限制與勝負都依當下陣營。組隊被否決不會再翻牌。
  - 變體二：7 張抽 5 張，開局正面放在 5 個任務上，該任務開始時換邊。正義方蘭斯洛特只能出成功，邪惡方蘭斯洛特必須出失敗。
- **王者之劍**：隊長提案時把劍交給隊長以外的一名隊員。所有任務牌打出後、公開前，持劍者可以翻轉另一名隊員的任務牌（成功↔失敗）並看到原本的牌，也可以不使用；公開結果時所有人會知道誰翻了誰的牌。
- 規則同時寫在 `lib/features/game/game_model.dart`（一機）與 `functions/src/rules.ts`（伺服器），測試為 `test/expansion_test.dart` 與 `functions/test/expansions.test.ts`。
- 更新後端需部署 `setExpansions`、`createRoom`、`joinRoom`、`startGame`、`move`。使用擴充的房間會拒絕 protocolVersion 3 以下的舊版 App。

## 多機遊玩（Firebase）

Firebase 專案：`avalon-shadow-council`（地區 `asia-east1`）。

```
手機 ──呼叫──▶ Cloud Functions（functions/src）──寫入──▶ Firestore
  ◀──即時同步── rooms/{房號}                 公開桌面：座位、隊長、隊伍、揭曉後的票、記分
  ◀──即時同步── rooms/{房號}/private/{玩家}   只有本人能讀：自己的角色與情報
                rooms/{房號}/secret/state     任何手機都讀不到：全員角色、未揭曉的票與任務牌
```

- 遊戲狀態不能由手機直接寫入 Firestore（`firestore.rules`），遊戲動作都經過伺服器檢查；語音連線訊息則有獨立的成員及收件人權限。
- **Google 登入**（2026-11-17 起）：多機遊玩要先用 Google 帳號登入，一機遊玩和跟電腦遊玩不需要。換手機或重裝 App 後，登入同一個帳號就能回到原座位；其他玩家只看得到暱稱。手機上原有的匿名帳號登入時會升級成 Google 帳號（同一個人）。雲端功能設定 `REQUIRE_GOOGLE=true`（寫在 `functions/.env.avalon-shadow-council`）時，匿名帳號不能開房或坐新座位；模擬器和測試不設這個值，照樣用匿名帳號。
  - Android 的 Google 登入要在 Firebase 登記建置用簽章的指紋：這台電腦的測試簽章已登記。用別台電腦（例如 GitHub 自動建置）建出來的 App 要另外登記才能登入：`firebase apps:android:sha:create <App ID> <SHA-1>`。
- **防濫用**：同一個帳號一小時內最多開 10 個房間；10 分鐘內輸入 20 次不存在的房號後，要等一段時間才能再試（`functions/src/limits.ts`，紀錄存在只有伺服器讀得到的 `limits/{帳號}`）。
- **斷線由電腦代理**：每支手機每 20 秒向伺服器報到一次（`rooms/{房號}/presence/{玩家}`，只有伺服器讀得到）。遊戲停住一陣子後（房主 30 秒、其他人 45 秒），手機會請伺服器檢查；超過 60 秒沒報到的玩家會被標成「電腦代理」（座位上顯示機器人圖示）。輪到他時，若電腦玩家伺服器（見下一項）有設定，就由單人模式那一套電腦照他那個座位能知道的資訊代打，也會發言；沒設定或連不上時，改由 `functions/src/proxy.ts` 的簡單代理（確認身分、組隊、投票、出牌、湖中女神、刺殺；王者之劍一律不用）。結果畫面至少留 6 秒才繼續。玩家回到 App 會立刻報到並拿回座位，之後由本人操作。主動按「離開」仍然會中止對局。舊版 App（通訊協定 3 以下）不會報到，也不會被代理。
- **多人搭配電腦**：房主可以在大廳的空位按「加入電腦」把電腦排進來（✕ 移除），並點「電腦：一般」切換難度（新手／一般／高手）。要開啟「依序發言」電腦才會說話。電腦用的就是單人模式那一套（`lib/features/solo`），由獨立的 Dart 伺服器 `bot_server/` 執行；雲端裁判在輪到電腦時（由手機的 `nudge` 觸發，房主的手機優先）把整局狀態交給它，回來的每一步都照 `functions/src/rules.ts` 檢查後才執行。大家說的話記在房間文件的 `talk`：電腦的發言是文字，人在自己的發言回合可以打一句話（和單人模式同一個解析器）。設定了這台伺服器之後，斷線的玩家也由它接手，回來即交還；伺服器連不上時退回 `functions/src/proxy.ts` 的簡單代理。
  - 伺服器設定：雲端功能的環境變數 `BOT_SERVER_URL`、`BOT_SERVER_SECRET`（16 字元以上，和伺服器的 `BOT_SERVER_SECRET` 相同）。沒設定時不能加入電腦。
  - 本機試玩：`dart compile exe bot_server/bin/server.dart -o build/bot_server.exe`，以 `PORT=8099 BOT_SERVER_SECRET=...` 執行；再以 `BOT_SERVER_URL=http://127.0.0.1:8099 BOT_SERVER_SECRET=... firebase emulators:start --only auth,firestore,functions` 啟動模擬器；App 用 `--dart-define=FIREBASE_EMULATOR_HOST=10.0.2.2` 建置。整合測試：同樣匯出這兩個變數後 `npm run test:emulator`。
  - 部署（2026-11-17 已部署）：電腦伺服器在 Cloud Run 的 `avalon-bots`（asia-east1，最多 1 台、沒人用時 0 台；只開 1 台是因為每局電腦的想法存在伺服器記憶體裡）。`.gcloudignore` 只上傳 `Dockerfile`、`lib/`、`bot_server/`。更新伺服器：
    ```sh
    gcloud run deploy avalon-bots --source . --region asia-east1 --allow-unauthenticated       --min-instances 0 --max-instances 1 --memory 512Mi --env-vars-file <含 BOT_SERVER_SECRET 的 yaml>
    ```
    網址與密鑰寫在 `functions/.env.avalon-shadow-council`（不進 git），之後 `firebase deploy --only functions` 會一起帶上。換到樹莓派時，只要把網址改成樹莓派的位址再部署一次雲端功能。
  - 新增的雲端功能：`setBot`、`setBotLevel`、`say`、`nudge`；新版 App 以 protocolVersion 5 連線，有電腦的房間會拒絕舊版 App。
  - 跨局記憶：有電腦的對局結束後，伺服器會保留這局（`rooms/{房號}/pastGames`，只有伺服器讀得到）。下一局電腦會記得同一個房間最近 5 局裡跟在座真人發生過的事（依帳號對人，不依座位），開場可能提起；和單人模式一樣只影響台詞。
  - 限制：伺服器重啟時，電腦會忘記「原本打算怎麼投」，但遊戲照常進行。
- **電腦玩家語音**：電腦的台詞多半是當場組出來的（300 局就有 8 千多種不同的句子），所以不錄整句，而是錄「片段」：在標點和數字處切開（`lib/features/solo/voice_lines.dart`），數字連同單位另錄（「3號」「第1次」）。約 2,160 段就能唸出所有台詞，9 位電腦各一套聲音。播放時整句一次載入、無縫接起來，標點處插入短暫停頓。某句只要有一段沒錄到，那句就只顯示文字。單人和多人模式都會念；音效設定裡可以關掉、調音量、按「試聽電腦語音」。不搶語音通話的音訊。
  - 目前的聲音是用 Gemini 語音設計做的（台灣口音，9 位各一個 AI 聲音，App 內有註明）。做法見 [tool/voice/README.md](tool/voice/README.md)。
  - 錄音清單：`VOICE_SCRIPT_OUT=tool/voice/script.csv VOICE_SCRIPT_GAMES=3000 flutter test test/voice_script_test.dart`（跑模擬局並展開台詞庫；修改台詞後要重跑，字沒變的片段不必重錄）。
  - 剪靜音：語音引擎在每段頭尾留約 1.4 秒空白，`python tool/voice/trim_voices.py <資料夾>` 會剪掉並壓縮（需要 ffmpeg：`winget install Gyan.FFmpeg`），放進 `assets/voice/<人物>/<編號>.mp3`。
  - 已錄清單：錄好、重錄或刪掉片段後執行 `python tool/voice/index_voices.py`，更新 `assets/voice/recorded.txt`。App 只看這份小清單判斷哪些片段有錄音，不讀 Flutter 列出全部素材的清單（兩萬多個語音檔，讀一次會讓手機瀏覽器停住半秒）。`test/bot_voices_test.dart` 會檢查清單和實際檔案一致。
  - `python tool/voice/make_voices.py --missing` 列出每位電腦還缺幾段。`make_voices.py` 也能直接用 edge-tts 錄，但微軟會限速、會擋，不適合錄全部。
  - 錄好的 mp3 不放進 git（太大），要在建置 App 的電腦上產生。9 位全部錄完約 130 MB。
- 語音連線：同一對玩家連上之後，重連次數重新計算（連續失敗 4 次才放棄）；報到漏掉一兩次不算斷線，連續三次失敗才結束語音。
- 規則在兩處各有一份：`lib/features/game/game_model.dart`（一機）與 `functions/src/rules.ts`（多機）。修改規則時兩邊都要改，並同步更新兩邊的測試。

### 首次設定（只需一次）

1. Firebase Console 將專案升級為 **Blaze 方案**（Cloud Functions 需要），建議同時設定預算提醒。
2. 啟用 Firestore（地區選 `asia-east1`）與 Authentication 的「匿名」登入。
3. 部署伺服器、安全規則與自動清除設定（房間建立或更新狀態時續期 24 小時，到期即拒絕存取；TTL 在背景清理文件）：

   ```sh
   cd functions && npm install && cd ..
   firebase deploy --only firestore,functions
   ```

> 函式需要允許公開呼叫（`invoker: 'public'`），身分由函式內的 Firebase 登入憑證檢查。若函式第一次建立失敗，之後的「更新」部署不會補上公開權限，呼叫會得到 403；此時刪除函式（`firebase functions:delete …`）再重新部署即可。

### 不連雲端，用模擬器測試

需要 Java 21。啟動模擬器後，執行 App 時指定模擬器位址：

```sh
firebase emulators:start --only auth,firestore,functions
flutter run --dart-define=FIREBASE_EMULATOR_HOST=10.0.2.2      # Android 模擬器
flutter run --dart-define=FIREBASE_EMULATOR_HOST=192.168.x.x   # 實體手機（同一個 Wi-Fi 下電腦的 IP）
```

測試版（debug）允許連到模擬器的非加密連線；正式版不允許。要連同電腦玩家一起測，見上方「多人搭配電腦」的本機試玩步驟。Android 模擬器空間不夠時，可以用 `flutter build apk --debug --target-platform android-x64` 建置較小的測試版。

## 多機即時語音（自建 WebRTC）

沿用手機間直連的 full-mesh 架構，使用 `flutter_webrtc`；已移除 LiveKit SDK、Token 呼叫與付費語音服務依賴。Firestore 只同步加入狀態和連線訊息，聲音不經 Firebase。**目前預設只用公開 STUN 嘗試直連，不使用 TURN，也不呼叫 `voiceIce` 取得中繼帳密。** 沒有按分鐘收費的語音 API，原本的 Firebase 用量仍可能產生費用。

### 更新與啟動

```sh
cd functions
npm install
npm test
cd ..
firebase deploy --only firestore,functions:createRoom,functions:leaveRoom --project avalon-shadow-council
flutter pub get
flutter run
```

必須部署新的安全規則、TTL 及房間函式，並建立**新房間**，舊房間沒有新的語音識別碼。直連模式不需要部署 `voiceIce` 或準備 TURN 主機／金鑰。iOS 需在 Mac 上重新編譯；原生套件更新不能只做 hot reload。不需要建立 LiveKit 帳號或填 LiveKit 金鑰。

### 先測直連

兩支手機安裝同一版 App，加入同一個新房間，兩邊各按「加入語音」。顯示 `語音 1/1 人` 代表已連上對方，再開麥測雙向聲音。輪流測「同一個 Wi-Fi」、「一支 Wi-Fi、一支行動網路」及「兩支都用行動網路」，並記錄各組合是否成功。若持續顯示 `0/1 人`，可切換網路、離開語音後重新加入；無法直連時不會自動使用任何付費中繼。最好戴耳機或分開測，避免回授影響判斷。

### 使用方式

- 僅多機模式顯示「加入語音」。加入時先聆聽，按麥克風才要求錄音權限並收音；一機模式不建立連線、不要求權限。
- 每人都要加入語音。畫面顯示實際連線數／其他已加入人數，例如 `語音 3/4 人`，以及說話提示；顯示加入成功不代表所有其他手機均已連上。
- 所有對手共用一份本機麥克風收音；關閉麥克風會停止收音軌，重新開啟時替換音軌，不必重建整個語音房。
- 大廳與對局共用通話，看秘密身分與動畫時仍能靜音。離開語音／整個房間會停止麥克風並關閉連線。
- 麥克風權限被擋下時，會顯示依平台（iPhone Safari、Android、App）重新開啟權限的步驟；加入語音失敗時，提示後方附上錯誤代碼，回報問題時請一併提供。
- 連線失敗會限次退避重試；持續部分無聲時，可離開語音再加入或切換網路。本輪先確認直連成功的網路組合，再決定是否需要中繼。

### 自架 coturn（跨網路時建議配置）

此節供未來需要中繼時使用；目前直連測試不需要執行。

1. 準備能從外網連到的 Linux 主機，安裝 coturn，例如 Ubuntu 的 `sudo apt install coturn`。
2. 將 `infra/voice/turnserver.conf.example` 複製成 `/etc/turnserver.conf`。修改 `realm`、外網／內網 IP（若主機在 NAT 後）及 `static-auth-secret`；用密碼產生器建立至少 32 位元組的隨機 Secret。不要把真實 Secret 寫入範例檔、Flutter 或 Git。
3. 開放主機防火牆與路由器的 `3478/UDP`、`3478/TCP`、`49160–49259/UDP`。雲端安全群組也須允許；家用網路若是 CGNAT，單靠路由器轉發無法讓外網連入。
4. 執行 `sudo systemctl enable --now coturn`；修改設定後執行 `sudo systemctl restart coturn`。
5. 複製 `functions/.env.example` 為被 Git 忽略的 `functions/.env.avalon-shadow-council`，填入：

   ```dotenv
   VOICE_TURN_URLS=turn:voice.example.com:3478?transport=udp,turn:voice.example.com:3478?transport=tcp
   VOICE_TURN_SECRET=與伺服器static-auth-secret相同的值
   ```

6. 部署 `firebase deploy --only functions:voiceIce --project avalon-shadow-council`。以 `flutter run --dart-define=VOICE_ENABLE_TURN=true`（或對應的 build 指令）重新編譯安裝，手機重新加入語音即可取得設定，不必把 TURN 密碼編進 App。未明確開啟此旗標的 App 仍只使用 STUN 直連。

`voiceIce` 只接受仍在有效房間中的玩家，透過 coturn REST HMAC 簽發四小時的短期帳密。共享 Secret 留在後端環境變數與 coturn 設定中。此版不會在通話中更新 TURN 帳密，超過四小時請重新加入語音。已有環境 Secret 管理機制時，應從該機制注入 `VOICE_TURN_SECRET`。

範例提供 UDP／TCP TURN，未包含 TLS 憑證。若要支援只允許 TLS 的網路，需為 coturn 加上有效憑證、移除 `no-tls`、開放 TLS 連接埠，再將 `turns:voice.example.com:5349?transport=tcp` 加進網址列表。這些步驟是配置範本；本次沒有替你租主機或部署 TURN。

參考 [WebRTC TURN 說明](https://webrtc.org/getting-started/turn-server)、[coturn 官方設定](https://github.com/coturn/coturn/blob/master/examples/etc/turnserver.conf) 與 [Flutter WebRTC API](https://flutter-webrtc.org/docs/flutter-webrtc/api-docs/rtc-peerconnection/)。

### 權限與驗證範圍

- 語音狀態每 30 秒更新，約 90 秒未更新就視為離線；TTL 負責最終清除，App 不等待 TTL 才關閉失聯玩家。房間重建、玩家重入及重試都有獨立識別，避免套用舊的 offer／answer／ICE 訊息。
- 安全規則只允許有效房間成員寫自己的語音狀態，發送者不能冒用 UID，連線訊息只允許接收者讀取。遊戲資料仍由 Cloud Functions 裁決，語音不交換身分或未公開投票。
- 房間與私人身分文件的伺服器讀取都要求尚未到期的有效成員；私人文件另外限制為本人 UID。後端房間操作共用到期檢查，期限缺漏或格式錯誤也拒絕操作，不以 TTL 是否已刪除作為判斷。
- 離房交易會同步刪除本人的私人身分文件與語音狀態。過期、已刪除房間或已讓出席位仍可重試清理本人的殘留資料；清理不會替過期房間續期。伺服器撤權不會回收已下載的本機筆記。
- 多機操作附上本局識別與輪次；伺服器拒絕舊局或舊輪的操作。畫面補收到跨輪更新時重設翻牌與飛行動畫，離房、撤權或對局中止時取消待執行操作並返回房間。
- 語音信令期限使用校正後的伺服器時間。同帳號在另一裝置加入時，舊裝置會關閉連線；延遲完成的開麥請求不能覆蓋之後的靜音狀態。
- 不啟用錄音或轉錄。P2P 會讓通話對方得知網路連線位址；需隱藏對方 IP 時應另做強制 TURN 模式與頻寬評估。
- iOS 已宣告麥克風用途和背景音訊；Android 已宣告錄音和網路權限。本版以 App 在前景使用為主，Android 尚無背景麥克風服務。
- `flutter test` 涵蓋 10 人的模擬握手、ICE 提早到達、重試與舊訊息隔離、離房清理、麥克風拒絕及大廳到對局共用通話。`npm test` 驗證 TURN 短期帳密；`npm run test:emulator` 驗證 Firebase 成員／訊息權限及完整遊戲。
- 自動測試不等於真實音訊驗證。仍需至少兩支實體手機測雙向聲音、拒絕麥克風後重試、關麥後系統收音指示、Wi-Fi 與行動網路互通、耳機和背景行為。十人 mesh 每支手機最多九條連線，發熱與電量必須用實機量測，再決定是否改成自架 SFU。

## 隱私與限制

- 一機模式每次秘密操作都有交接遮罩；App 進入背景時重新隱藏秘密畫面。適合彼此信任的現場玩家，無防窺或截圖阻擋。
- 多機語音在 App 離開畫面（回桌面、切到其他 App）時自動關麥，避免 iOS 持續顯示麥克風使用中；仍可繼續聽，回來後由本人再開麥。
- 多機模式的秘密由伺服器保管；房主也看不到別人的身分。遊戲開始後無法加入新玩家；暫時離開保留座位，離開房間則釋出座位，進行中的對局會中止並通知其他人。
- 多機模式沒有一般的文字聊天；有電腦的房間裡，輪到自己發言時可以打一句話給電腦讀（每次發言最多 3 句、每句 120 字，所有人看得到）。多機沒有戰績。跨網路語音建議設定自架 TURN。平台檔案使用開發用應用程式識別碼（`com.example.*`），上架前需更換並重新執行 `flutterfire configure`。

## 驗證

```sh
python tool/prepare_bot_dialogue.py --check # 單人台詞草案與正式資料庫一致性
flutter analyze
flutter test

cd functions
npm test                # 伺服器規則（對應 game_model_test.dart）
npm run test:emulator   # 完整多人對局、權限撤銷、到期與孤兒文件清理（到期測試僅操作模擬器）
npm run test:cloud      # 同樣的測試，直接打已部署的正式環境；正式環境要求 Google 登入後，匿名測試帳號會被擋，要暫時拿掉 REQUIRE_GOOGLE 再部署才能跑
```

「電腦加入多人房」的整合測試需要電腦玩家伺服器在本機跑著，並匯出 `BOT_SERVER_URL`、`BOT_SERVER_SECRET`，否則會自動略過；CI 目前沒有跑這一項。「電腦伺服器連不上」的測試則是把 `BOT_SERVER_URL` 指到不存在的位址並設 `BOT_SERVER_DOWN=1`（約 20 秒後，電腦座位改由簡易代理出手）。

單人 BOT 的目前策略見 [中文決策規則](docs/solo_bot_rules.md)，資料欄位、資訊權限與 V2 已啟用範圍見 [實作契約](docs/solo_bot_data_contract.md)。修改 JSON 台詞後，先執行 `python tool/prepare_bot_dialogue.py` 更新正式資料庫；未知條件不會自動執行。

### GitHub Actions

每次分支 push、PR 更新會執行 [Avalon CI](.github/workflows/ci.yml)。在 GitHub 的 Actions 頁面查看四項檢查：

- **Flutter tests and Web build**：靜態檢查、完整 Flutter 測試與覆蓋率、Web release 編譯。
- **Server rules and Firebase integration**：後端規則測試，以及 Auth／Firestore／Functions 模擬器的多人對局、權限與語音信令測試。
- **Android debug build**：Android APK 編譯。成功後可從該次執行的 Artifacts 下載 `avalon-android-debug`；Web 產物為 `avalon-web`，保留 7 天。
- **iOS build (no signing)**：在 macOS 上完整編譯 iOS release（不簽章），確認 iOS 能建置；簽章、麥克風、Google 登入回跳與背景恢復仍要用真機驗證。

### 正式簽章（上架前）

Android release 會讀取 `android/key.properties`（`storeFile`、`storePassword`、`keyAlias`、`keyPassword`，不進 git），或建置機的環境變數 `ANDROID_KEYSTORE`、`ANDROID_KEYSTORE_PASSWORD`、`ANDROID_KEY_ALIAS`、`ANDROID_KEY_PASSWORD`。兩者都沒有時，release 會改用 debug 金鑰並顯示警告，商店不接受這種檔案；要給商店的建置請設 `REQUIRE_RELEASE_KEY=true`，找不到正式金鑰就直接建置失敗。上架前還要把 `applicationId`（目前是 `com.example.avalon_shadow_council`，商店不接受 `com.example`）改成自己的，並在 Firebase 重新登記 Android App 與新簽章的 SHA。

CI 固定使用 Flutter 3.50.0、Node 22、Java 21 與 Firebase CLI 15.30.0。模擬器測試使用 `demo-avalon-ci`，不需 Firebase 金鑰、不執行正式環境測試或部署。同一分支有新提交時會取消尚未結束的舊執行。

語音測試目前涵蓋模擬連線與控麥流程；CI 尚未加入實際音訊傳輸測試，也無法替代真機麥克風、耳機、背景行為與發熱驗收。Android 產物是測試用 APK；iPhone 不能安裝 APK。

## 程式結構

- `lib/core/`：主題、素材路徑與共用元件。
- `lib/features/home/`：首頁與一機／單人練習設定。
- `lib/features/lobby/`：房間設定模型與依人數的預設角色（`role_presets.dart`）。
- `lib/features/rules/`：遊戲規則與新手教學畫面。
- `lib/features/online/`：多機遊玩的連線服務、房間大廳與連線版遊戲來源。
- `lib/features/online/voice/`：語音控制器、WebRTC 音訊傳輸與 Firestore 連線協調、麥克風及說話狀態元件。
- `lib/features/game/game_model.dart`：一機遊玩的遊戲狀態與規則。
- `lib/features/game/game_session.dart`：遊戲桌面讀取的介面（`GameSession`），一機與多機各有實作。
- `lib/features/solo/`：本機電腦裁判、每位電腦的資訊快照、決策評分（`bot_brain.dart`）、風格（`bot_style.dart`）、難度（`bot_difficulty.dart`）與模板發言；多人房的電腦牌桌（`bot_table.dart`、`bot_service.dart`，不依賴 Flutter，伺服器共用）；台詞切片（`voice_lines.dart`）。
- `lib/core/bot_voices.dart`：播放電腦語音。
- `bot_server/`：電腦玩家伺服器（純 Dart HTTP，直接引用 `lib/features/solo`）；根目錄 `Dockerfile` 用來建置它。
- `tool/voice/`：語音錄音清單與錄製、剪輯工具。
- `lib/features/notebook/`：玩家／遠征筆記、本機儲存、橫向雙頁與靜態羊皮紙繪製。
- `lib/features/game/game_screen.dart`：遊戲桌面、秘密操作與揭曉畫面。
- `lib/features/table/`：桌面、卡牌、記分板與動畫元件。
- `functions/`：Cloud Functions（TypeScript）：規則、房間管理與測試。
- `firestore.rules`：Firestore 安全規則。

遊戲背景與人數可參考 [Indie Boards & Cards 官方介紹](https://indieboardsandcards.com/our-games/the-resistance-avalon/)。本專案未包含官方插畫及 Logo。

高手 NPC 本次診斷、投票重評與測試說明：[solo_expert_diagnosis.md](docs/solo_expert_diagnosis.md)。
正式台詞可直接編輯 [bot_dialogue_natural.txt](docs/bot_dialogue_natural.txt)，每種情境四句，修改後執行 `python tool/prepare_bot_dialogue.py`。

## iPhone PWA 與離線遊玩

GitHub 儲存庫的 **Settings → Pages** 選用 **GitHub Actions**。讓 `Publish Avalon PWA` 工作流程出現在預設分支後，就能從 Actions 手動執行發布。工作流程依 Pages 的實際路徑建置，再上傳打包後的發布目錄。

### 建置與上傳到 Cloudflare Pages（目前的發布方式）

使用 Flutter 3.50.0。建置前先刪掉 `build/web`：這個版本在 Windows 上沒清空就重建，有時會漏掉 `manifest.json` 等檔案。

```powershell
Remove-Item -Recurse -Force build/web -ErrorAction SilentlyContinue
flutter build web --wasm --release --base-href / --no-web-resources-cdn --pwa-strategy=none
$pwaPath = python tool/prepare_pwa.py
```

把 `$pwaPath`（`build/pwa/<版本>/`）整個資料夾手動上傳到 Cloudflare Pages。在 Git Bash 執行時，要在指令前加 `MSYS_NO_PATHCONV=1`，否則 `--base-href /` 會被改成 Windows 路徑。

- **WebAssembly 與效果**：`--wasm` 會同時產生 WebAssembly 版和 JavaScript 版，瀏覽器自動選擇。WebAssembly 版畫完整的動畫與特效；不支援的瀏覽器（例如 iOS 18.2 以前的 Safari）會拿到 JavaScript 版，改畫精簡效果（`lib/core/effects.dart`）。量測結果：在模擬手機速度（CPU 降速 4 倍、3 倍解析度）下，JavaScript 版效果全開約 41 fps、精簡效果約 53 fps，WebAssembly 版效果全開約 60 fps。
- **`_headers`**：打包腳本會在發布目錄產生 Cloudflare Pages 的 `_headers`，讓遊戲頁啟用跨來源隔離（COOP／COEP），WebAssembly 渲染器才能用多執行緒；少了它，WebAssembly 版效果全開只有約 44 fps。GitHub Pages 不能設定這種標頭。
- **登入頁**：隔離後 Google 的彈出式登入無法回報結果，所以網頁版的多機登入改走 `login/`（`web/login/index.html`，不隔離，與遊戲同網域共用登入狀態），登入後回到多機遊玩。新的網域要先加入 Firebase 主控台的 **Authentication → 設定 → 已授權網域**。
- **牌桌圖片**：單機牌桌（`web/table/`）使用 `assets/images/table/` 裡縮小過的卡牌、角色牌與籌碼，比原圖少用約一半記憶體。修改 `assets/images/cards|roles|tokens` 的圖片後執行 `python tool/make_table_images.py`（需要 Pillow）；`test/table_images_test.dart` 會在缺少縮圖時失敗。
- **避免讀取全部素材清單**：`Image.asset` 一律加上 `scale:`、改用 `ExactAssetImage` 而不是 `AssetImage`，程式也不直接讀 `AssetManifest`；`test/asset_lookup_test.dart` 會擋下違反的寫法。
- **量測**：網址加 `?perf` 會在左上角顯示每秒幀數、延遲幀數，以及目前是 Wasm／JS、多執行緒與否；加 `?demo&perf` 會自動對戰（7 位電腦、湖中女神），方便長時間觀察。

本機預覽（不含 `_headers`，所以是單執行緒）：

```powershell
python -m http.server 8000 --directory $pwaPath
```

預覽網址是 `http://localhost:8000/`。準備腳本會下載固定版本的 Noto Sans TC，並掃描 `build/web/`。腳本輸出的 `build/pwa/<版本>/` 才是發布目錄。NPC 的原始 MP3 位元組會按角色打包，Service Worker 根據索引提供原本的音檔路徑。發布站台需用 HTTPS。

在 iPhone 的 Safari 打開發布網址，選「加入主畫面」並開啟「以網頁 App 開啟」。連網遊玩時會按需儲存用到的圖片和音訊。按「下載遊戲素材」時才會下載完整的離線遊戲程式、渲染引擎、字型和素材。

要在飛航模式開新局，從主畫面開啟 Avalon，在「離線遊玩」選「下載遊戲素材」並等到顯示「離線準備完成」。需要完整的電腦玩家錄音時，再選「下載電腦語音」。下載時請保持 App 開啟。一般遊玩自動快取的 NPC 錄音最多保留 2,000 個檔案，完整離線語音另外保存。多機遊玩需要網路。

更新會在舊版本的頁面全數關閉後啟用。新版的遊戲核心會重新準備。從散裝 MP3 快取更新到語音包時，需要重新下載一次。之後只要語音包內容相同，切換遊戲版本仍會保留已下載的語音。若 iOS 清除了網站儲存空間，重新連網即可準備離線遊戲。
