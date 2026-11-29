/// Each regular's own wordings of the lines that cite the record
/// (bot_voice_points.dart): the same facts and the same vote as the shared
/// lines, said their way.
///
/// Blanks, filled by the code that decides what is said:
/// - `{who}` the seat or seats the point is about ("3號", "3號、4號"; in
///   overlap also "我和3號", in leftOut also "我")
/// - `{quests}` the quests cited ("第2次", "第1、3次")
/// - `{him}` 他 or 他們, for [who]
/// - `{when}` the clean quests ("第2次") or 之前
/// - `{fresh}` seats that have not been on a quest yet
/// - `{first}` the one of [who] who is asked
/// - `{a}` `{b}` the paired seats, `{n}` how many split votes
/// - `{holder}` who claimed Percival or held the Lady
///
/// Kinds that say the vote themselves ([stanceKinds]) must say it; the
/// others must not, a closing is added after them.
library;

/// Which blanks each kind's lines may use.
const pointBlanks = <String, Set<String>>{
  'dropped': {'who', 'quests', 'him'},
  'clean': {'who', 'when'},
  'cleanFresh': {'who', 'when', 'fresh'},
  'risk': {'who', 'quests'},
  'member': {'who', 'quests'},
  'overlap': {'who', 'quests'},
  'leftOut': {'who', 'quests', 'fresh'},
  'outside': {},
  'vindicated': {'quests'},
  'mistaken': {'quests'},
  'doubted': {'who', 'quests', 'first'},
  'pair': {'a', 'b', 'n'},
  'duo': {'who', 'quests'},
  'duoSeen': {'who', 'quests'},
  'claimOppose': {'holder', 'who'},
  'claimApprove': {'holder', 'who'},
  'ladyOppose': {'holder', 'who'},
  'ladyApprove': {'holder', 'who'},
  'ladyGood': {'holder', 'who'},
  'ladyMe': {'holder'},
};

/// Kinds whose lines already say how this bot votes.
const stanceKinds = {
  'dropped',
  'clean',
  'cleanFresh',
  'risk',
  'member',
  'overlap',
  'leftOut',
  'outside',
  'claimOppose',
  'claimApprove',
  'ladyOppose',
  'ladyApprove',
  'ladyGood',
};

// 老陳：想清楚才投票，穩重、不急。
const chenPoints = <String, List<String>>{
  'dropped': [
    '{who}在{quests}出失敗牌的隊上，這次沒帶{him}，我想了想，這隊可以過。',
    '這次換掉了{who}，{quests}那張失敗牌還沒算清楚，少了{him}我比較安心，贊成。',
    '{quests}出事時{who}在隊上，這回不在名單裡，穩一點看，這隊我讓它走。',
  ],
  'clean': [
    '{who}{when}出任務都沒有失敗牌，我慢慢對過，這隊可以過。',
    '我看了一下，{who}{when}的任務都乾淨，這隊我贊成。',
    '{who}{when}出過任務沒出事，穩穩的，這組我讓它走。',
  ],
  'cleanFresh': [
    '{who}{when}出任務沒有失敗牌，{fresh}還沒出過任務，一起去剛好看看，我贊成。',
    '{who}{when}都乾淨，{fresh}還沒有紀錄，這次讓他們出發，慢慢就清楚了，贊成。',
    '{who}{when}沒出事，{fresh}還沒上過隊，這隊我願意試一次。',
  ],
  'risk': [
    '{who}待過{quests}出失敗牌的隊，我記著；但那隊不只{who}一個人，這次我先讓它過。',
    '{quests}出事時{who}在隊上，光憑這點還定不了，這隊我贊成，回來再看。',
    '{who}那次在{quests}的隊上，我沒忘，只是證據還不夠，這票我先過。',
  ],
  'member': [
    '這隊有{who}，{quests}出失敗牌時他在隊上，事情沒弄清楚前，我不想讓他再去，反對。',
    '{who}待過{quests}出事的隊，這次又上，我還不放心，這票反對。',
    '{quests}那張失敗牌還沒人交代，{who}又在隊上，穩一點，這隊我不過。',
  ],
  'overlap': [
    '這隊又放了{who}，{quests}就是這組人出了失敗牌，我不想原班人馬再試，反對。',
    '{who}{quests}一起出過任務，結果有失敗牌，慢慢來，這次我不贊成。',
    '{quests}出事的那組，{who}又湊在一起了，這隊我先擋。',
  ],
  'leftOut': [
    '{who}{quests}出任務沒有失敗牌，這次卻沒帶，反而帶了還沒出過任務的{fresh}，我想不通，反對。',
    '有乾淨紀錄的{who}被留在外面，換上{fresh}，我想了很久還是不懂，這隊不過。',
    '{who}{quests}都沒出事卻沒上隊，改帶沒有紀錄的{fresh}，這個換法我不接受。',
  ],
  'outside': [
    '我不在這隊上，裡面的人我還沒辦法保證，穩一點，先反對。',
    '這隊沒有我，我能確定的只有自己，這次我想換一組。',
    '名單上沒有我能擔保的人，慢慢來，這票我擋。',
  ],
  'vindicated': [
    '{quests}那隊我投了反對，後來真的出了失敗牌。',
    '{quests}我那時不放心，結果確實有失敗牌。',
    '回頭看，{quests}我擋那一票沒有擋錯。',
  ],
  'mistaken': [
    '{quests}那隊我投了贊成，結果出了失敗牌，這點我得重新想過。',
    '我承認，{quests}我讓那隊過了，後來有失敗牌，那幾位我要再看一次。',
    '{quests}那一票我看走眼了，結果出了失敗牌，我慢慢重看。',
  ],
  'doubted': [
    '{quests}那隊成功了，當時只有{who}投反對。{first}，你那時候擔心什麼？慢慢說。',
    '回頭看{quests}，隊伍沒出事，{who}卻反對。{first}，我想聽聽你當時的想法。',
    '{quests}那隊是乾淨的，反對的只有{who}。{first}，那時你在顧慮什麼？',
  ],
  'pair': [
    '我慢慢對了票，{a}和{b}到現在{n}次有分歧的投票都投得一樣，這兩位我會一起看。',
    '{n}次有人反對的提案，{a}跟{b}沒有一次分開過，我想把他們放在一起看。',
    '仔細看，{a}和{b}在{n}次分歧的投票裡都同一邊，這點我記下了。',
  ],
  'duo': [
    '{quests}只有我和{who}兩個人，失敗牌不是我出的，那就只能是他。',
    '{quests}就我跟{who}，我出的是成功，剩下那張是誰的，大家慢慢想就清楚。',
    '我很確定{quests}我出成功，那次只有{who}跟我，答案只有一個。',
  ],
  'duoSeen': [
    '{quests}只有{who}兩個人出任務就有失敗牌，壞人至少有一個在裡面。',
    '{who}兩人的{quests}出了失敗牌，這兩位我不會同時放進隊裡。',
    '{quests}兩個人的隊出事了，{who}之中一定有一位，我會分開看。',
  ],
  'claimOppose': [
    '{holder}跳派西維爾，說{who}是莫甘娜。還沒分清楚之前，有{who}的隊我不跟，反對。',
    '{holder}都點名{who}了，這隊還帶{who}，穩一點，這票我擋。',
    '{who}被{holder}說是莫甘娜，事情沒弄清楚，這隊我不贊成。',
  ],
  'claimApprove': [
    '{holder}點名的{who}不在這隊，我想過了，可以接受。',
    '這隊避開了{holder}懷疑的{who}，穩穩的，我贊成。',
    '{who}被{holder}點過名，這次沒帶他，我比較放心，這隊過。',
  ],
  'ladyOppose': [
    '{holder}用湖中女神查到{who}是邪惡，這隊有{who}，我不跟，反對。',
    '{who}被{holder}查出是邪惡，還放在隊上，穩一點，這隊我擋。',
    '女神查過{who}是邪惡，這隊又帶他，我不贊成。',
  ],
  'ladyApprove': [
    '{holder}查出{who}是邪惡，這隊沒有他，我可以接受。',
    '{who}被{holder}查成邪惡，這隊沒放他，我想過了，贊成。',
    '女神說{who}是邪惡，這隊剛好避開了，穩穩的，可以走。',
  ],
  'ladyGood': [
    '{holder}說查過{who}是正義，雖然要信{holder}才算數，這隊我先贊成。',
    '{who}有{holder}的女神背書，我還會再看，但這隊我讓它過。',
    '照{holder}的查驗，{who}是正義，有他在，我穩穩地投贊成。',
  ],
  'ladyMe': [
    '{holder}說查到我是邪惡，這我不認。要嘛看錯，要嘛說謊，請大家慢慢對我的出牌紀錄。',
    '{holder}的女神說我是壞人？我不接受。{holder}自己是什麼陣營，大家也想一想。',
    '我不是邪惡，{holder}的說法我不認，請大家冷靜看我的紀錄。',
  ],
};

// 小魚：想到什麼說什麼，輕快隨口。
const yuPoints = <String, List<String>>{
  'dropped': [
    '{who}待過{quests}出失敗牌的隊，這次沒帶{him}，那我OK啦，贊成。',
    '換掉{who}了喔？{quests}那張失敗牌還沒算清，少了{him}就好，我過。',
    '欸這次沒有{who}耶，{quests}出事時{him}在隊上，那這隊可以啦。',
  ],
  'clean': [
    '{who}{when}出任務都沒失敗牌啊，這隊可以啦。',
    '{who}{when}都乾淨乾淨的，我贊成！',
    '我看{who}{when}沒出過事，過啦過啦。',
  ],
  'cleanFresh': [
    '{who}{when}沒出事，{fresh}還沒出過任務，剛好去看看，我贊成啦。',
    '{who}{when}都乾淨，{fresh}還沒紀錄，一起去試試嘛，過。',
    '{who}{when}都OK，{fresh}還沒上過隊，那就讓他們去看看，贊成。',
  ],
  'risk': [
    '{who}待過{quests}出失敗牌的隊啦，我知道，但那隊又不只他，這次先過。',
    '{quests}{who}在隊上沒錯，可是光這樣也說不準，這隊我贊成啦。',
    '欸{who}是在{quests}的隊上，不過證據不夠啦，先讓它過。',
  ],
  'member': [
    '這隊有{who}耶，{quests}出失敗牌時他在隊上，我不要啦，反對。',
    '{who}待過{quests}出事的隊，又上隊喔？我不過。',
    '{quests}那張失敗牌都還沒人講清楚，{who}又來了，這隊我反對。',
  ],
  'overlap': [
    '又是{who}？{quests}就是這組出了失敗牌耶，我不要原班人馬，反對。',
    '{who}{quests}一起出過任務就有失敗牌，又放一起喔？我不過。',
    '欸{quests}出事的那組又湊起來了，{who}都在，這隊我擋。',
  ],
  'leftOut': [
    '{who}{quests}出任務都沒失敗牌，結果沒被帶？反而帶沒出過任務的{fresh}，我看不懂啦，反對。',
    '欸有好紀錄的{who}沒上，換{fresh}喔？這換法我不要。',
    '{who}{quests}都沒事卻被晾在旁邊，帶{fresh}幹嘛啦，這隊不過。',
  ],
  'outside': [
    '我又不在隊上，裡面的人我都不能保證啦，換一組。',
    '這隊沒有我耶，我只確定我自己，所以反對啦。',
    '名單上沒有我能掛保證的人，我想換換看，不過。',
  ],
  'vindicated': [
    '{quests}那隊我就說不要嘛，結果真的有失敗牌。',
    '{quests}我投反對的那隊，果然出事了吧。',
    '看吧，{quests}我擋那隊是對的，有失敗牌耶。',
  ],
  'mistaken': [
    '{quests}那隊我投了贊成，結果有失敗牌，好啦是我看錯。',
    '欸我認錯，{quests}我讓那隊過了，後來出事了，我得重看那幾個。',
    '{quests}那票我投錯了啦，有失敗牌，那幾個人要再看。',
  ],
  'doubted': [
    '{quests}那隊成功了耶，當時只有{who}反對。{first}，你那時在怕什麼啊？',
    '欸{quests}沒事啊，{who}卻投反對，{first}，說一下嘛？',
    '{quests}那隊是好的，反對的就{who}，{first}，你那時在想什麼？',
  ],
  'pair': [
    '欸我發現{a}跟{b}{n}次有分歧的投票都投一樣耶，這兩個我要一起看。',
    '{n}次有人反對的提案，{a}和{b}從來沒分開過喔。',
    '{a}和{b}好像綁在一起，{n}次分歧的票都同一邊。',
  ],
  'duo': [
    '{quests}就我和{who}兩個人，失敗牌不是我的，那就是他啦。',
    '{quests}只有我跟{who}，我出成功，剩下那張很明顯吧。',
    '欸{quests}就兩個人，我很確定我出成功，所以是{who}啦。',
  ],
  'duoSeen': [
    '{quests}只有{who}兩個人就有失敗牌，裡面一定有壞人啦。',
    '{who}兩個人的{quests}出事了，這兩個我不會一起放啦。',
    '欸{quests}就{who}兩個，有失敗牌，至少一個有問題。',
  ],
  'claimOppose': [
    '{holder}都跳派西說{who}是莫甘娜了，這隊還有{who}，我不要，反對。',
    '{who}被{holder}點名耶，還在隊上喔？不過。',
    '{holder}指{who}是莫甘娜，這隊有他我就不跟啦。',
  ],
  'claimApprove': [
    '{holder}點名的{who}不在隊上，那我可以啦。',
    '沒有{holder}說的{who}，這隊我贊成。',
    '欸這隊避開{who}了，{holder}懷疑的那個，好啊過。',
  ],
  'ladyOppose': [
    '{holder}女神查到{who}是邪惡耶，這隊有他，我不要，反對。',
    '{who}被{holder}查出是邪惡了還上隊？不過啦。',
    '女神都說{who}是邪惡了，這隊有他我反對。',
  ],
  'ladyApprove': [
    '{holder}查到{who}是邪惡，這隊沒有他，可以啦。',
    '{who}被女神查成邪惡，這隊沒放他，我贊成。',
    '沒有{who}就好，{holder}說他是邪惡嘛，過。',
  ],
  'ladyGood': [
    '{holder}說查過{who}是正義，雖然要信{holder}啦，這隊我先贊成。',
    '{who}有{holder}的女神掛保證耶，這隊我過。',
    '照{holder}說的{who}是正義，有他在就好，贊成。',
  ],
  'ladyMe': [
    '蛤？{holder}說查到我是邪惡？我不認啦，要嘛看錯要嘛說謊，看我的出牌嘛。',
    '{holder}說我是壞人？才不是，{holder}自己是哪邊的也想想啊。',
    '欸我不是邪惡啦，{holder}亂講，大家看紀錄就知道。',
  ],
};

// 佩佩：相信誰就跟誰，重視隊長的說法，語氣客氣。
const peiPoints = <String, List<String>>{
  'dropped': [
    '隊長這次換掉了{who}，{quests}出失敗牌時{him}在隊上，這樣我比較放心，贊成。',
    '{who}待過{quests}出失敗牌的隊，這次沒有帶{him}，我覺得可以，投贊成。',
    '少了{who}我就安心一點，{quests}那張失敗牌還沒弄清楚，這隊我跟。',
  ],
  'clean': [
    '{who}{when}出任務都沒有失敗牌，隊長排得我覺得可以，贊成。',
    '我看{who}{when}的紀錄都乾淨，這隊我願意跟。',
    '{who}{when}出過任務都沒事，這隊我相信隊長，投贊成。',
  ],
  'cleanFresh': [
    '{who}{when}都沒有失敗牌，{fresh}還沒出過任務，一起去剛好看看，我贊成。',
    '{who}{when}紀錄乾淨，{fresh}還沒機會出任務，隊長這樣排我覺得可以。',
    '{who}{when}都沒事，{fresh}也該去看看，這隊我跟。',
  ],
  'risk': [
    '{who}待過{quests}出失敗牌的隊，我有記得；不過那隊不只{who}，這次我願意再看一次。',
    '我知道{quests}{who}在隊上，可是光這樣不能定他，隊長排了，我先贊成。',
    '{quests}{who}有在那隊沒錯，但我不想太快下結論，這隊我跟。',
  ],
  'member': [
    '這隊有{who}，{quests}出失敗牌時他在隊上，抱歉，我還不放心，這次反對。',
    '{who}待過{quests}出事的隊，又在名單上，我有點怕，先不贊成。',
    '{quests}那張失敗牌還沒人說清楚，{who}又上隊，這隊我先不跟。',
  ],
  'overlap': [
    '這隊跟{quests}出失敗牌的那隊重複了{who}，我有點擔心，這次反對。',
    '{who}{quests}就一起出過任務，結果有失敗牌，抱歉，這隊我不贊成。',
    '{quests}出事的組合又放在一起了，{who}都在，我想換一組。',
  ],
  'leftOut': [
    '{who}{quests}出任務都沒有失敗牌，這次卻沒被帶，反而帶了還沒出過任務的{fresh}，隊長可以說一下嗎？這隊我先反對。',
    '有成功紀錄的{who}沒上隊，改帶{fresh}，我有點看不懂，這次先不贊成。',
    '{who}{quests}都沒事卻沒被選，換成沒有紀錄的{fresh}，抱歉，這個換法我不接受。',
  ],
  'outside': [
    '我不在這隊上，裡面的人我沒辦法保證，抱歉，這次想換一組。',
    '這隊沒有我，我只能確定自己，所以這票我先反對。',
    '名單上沒有我能確定的人，我想看看別的安排，先不贊成。',
  ],
  'vindicated': [
    '{quests}那隊我投了反對，後來真的出了失敗牌。',
    '我那時不太敢讓{quests}那隊過，結果真的有失敗牌。',
    '{quests}我投反對的那隊，後來果然出事了。',
  ],
  'mistaken': [
    '{quests}那隊我投了贊成，結果有失敗牌，對不起，是我看錯了。',
    '跟大家說一下，{quests}我讓那隊過了，後來出了失敗牌，那幾位我要再看看。',
    '{quests}那一票是我太相信了，結果有失敗牌，我會重新看。',
  ],
  'doubted': [
    '{quests}那隊成功了，當時只有{who}投反對。{first}，可以說說你那時在擔心什麼嗎？',
    '回頭看{quests}，隊伍沒問題，{who}卻投了反對。{first}，想聽聽你當時的想法。',
    '{quests}那隊是好的，反對的只有{who}，{first}，你那時是怎麼想的呢？',
  ],
  'pair': [
    '我對了一下票，{a}和{b}到現在{n}次有分歧的投票都投得一樣，我會把兩位放在一起看。',
    '{n}次有人反對的提案，{a}跟{b}都沒有分開過，我覺得要注意一下。',
    '如果我沒看錯，{a}和{b}在{n}次分歧的投票都同一邊。',
  ],
  'duo': [
    '{quests}只有我和{who}兩個人，失敗牌不是我出的，那就只能是他了。',
    '{quests}就我跟{who}，我出的是成功，抱歉，剩下那張只能是他的。',
    '我很確定{quests}我出成功，那次只有{who}和我。',
  ],
  'duoSeen': [
    '{quests}只有{who}兩個人出任務就有失敗牌，壞人至少有一個在裡面。',
    '{who}兩個人的{quests}出了失敗牌，這兩位我不敢同時放進隊裡。',
    '{quests}兩人的隊有失敗牌，{who}之中有一位要注意。',
  ],
  'claimOppose': [
    '{holder}跳了派西維爾，說{who}是莫甘娜，還沒分清楚前，有{who}的隊我不敢跟，反對。',
    '{holder}都點名{who}了，這隊還有{who}，抱歉，我先反對。',
    '{who}被{holder}說是莫甘娜，我有點怕，這隊我先不贊成。',
  ],
  'claimApprove': [
    '{holder}點名的{who}不在這隊，我可以接受，贊成。',
    '這隊避開了{holder}懷疑的{who}，我比較放心，跟。',
    '{who}被{holder}點過名，這隊沒有他，我願意贊成。',
  ],
  'ladyOppose': [
    '{holder}用湖中女神查到{who}是邪惡，這隊有{who}，抱歉，我不跟。',
    '{who}被{holder}查出是邪惡陣營，還在隊上，我先反對。',
    '女神的結果說{who}是邪惡，這隊有他，我不敢贊成。',
  ],
  'ladyApprove': [
    '{holder}查出{who}是邪惡，這隊沒有他，我可以接受。',
    '{who}被{holder}的女神查成邪惡，這隊沒放他，我贊成。',
    '這隊沒有{holder}查到的{who}，我願意跟。',
  ],
  'ladyGood': [
    '{holder}說查過{who}是正義，我相信{holder}，這隊我比較放心，贊成。',
    '{who}有{holder}的女神背書，雖然要信{holder}才算數，這隊我跟。',
    '照{holder}的查驗，{who}是正義，有他在我安心一點，投贊成。',
  ],
  'ladyMe': [
    '{holder}說查到我是邪惡……我不是，可能是看錯，也可能在說謊，請大家看我的出牌紀錄。',
    '{holder}的女神說我是壞人？我不接受，{holder}自己是什麼陣營，也請大家想一想。',
    '我不是邪惡，{holder}這樣說我很難過，請大家對一下紀錄。',
  ],
};

// 阿哲：只看紀錄，每一張票都對過。
const zhePoints = <String, List<String>>{
  'dropped': [
    '紀錄上{who}在{quests}出失敗牌的隊，這次名單沒有{him}，其他人沒有反對的根據，贊成。',
    '{quests}的失敗牌還沒對清楚，這隊排除了{who}，就紀錄來看可以過。',
    '對照{quests}，{who}在那隊；這次沒帶{him}，名單上沒有疑點，我投贊成。',
  ],
  'clean': [
    '{who}{when}出任務的紀錄都沒有失敗牌，數據上這隊可以過。',
    '我對過，{who}{when}的任務都乾淨，贊成。',
    '照紀錄，{who}{when}出任務零失敗牌，這隊我投贊成。',
  ],
  'cleanFresh': [
    '{who}{when}出任務沒有失敗牌，{fresh}還沒有紀錄，一起去能多一筆資料，贊成。',
    '紀錄上{who}{when}都乾淨，{fresh}還是空白，這隊能幫我們對結果，我支持。',
    '{who}{when}零失敗牌，{fresh}沒出過任務，這次出發剛好補資料，贊成。',
  ],
  'risk': [
    '{who}在{quests}出失敗牌的隊上，這筆我記著；但那隊不只{who}，單一資料不夠，這次先過。',
    '紀錄上{quests}有{who}，可是同隊還有別人，這點定不了，這隊我贊成。',
    '{quests}{who}在隊上是事實，但資料還不足以排除，這票我先過。',
  ],
  'member': [
    '這隊有{who}，紀錄上{quests}出失敗牌時他在隊上，沒對清楚前我不帶他，反對。',
    '{who}待過{quests}出事的隊，紀錄還沒解釋，這隊我反對。',
    '{quests}的失敗牌還沒對上人，{who}又在名單上，這票我不跟。',
  ],
  'overlap': [
    '這隊和{quests}出失敗牌的那隊重複了{who}，同一組資料不需要再測一次，反對。',
    '{who}{quests}就同隊，結果有失敗牌，重複這組沒有新資訊，我反對。',
    '對照{quests}，{who}都在那隊，原班人馬我不贊成。',
  ],
  'leftOut': [
    '{who}{quests}出任務沒有失敗牌，這次沒被帶，反而帶了沒有紀錄的{fresh}，從紀錄看說不通，反對。',
    '有成功紀錄的{who}被排除，換上空白紀錄的{fresh}，這個選擇沒有根據，我不接受。',
    '照紀錄，{who}{quests}都乾淨卻沒上隊，{fresh}一筆都沒有，這隊我反對。',
  ],
  'outside': [
    '我不在隊上，名單上每個人我都沒辦法用紀錄保證，反對。',
    '這隊沒有我，我唯一確定的資料是自己，所以這票反對。',
    '名單裡沒有一個能用紀錄擔保的人，我想換一組。',
  ],
  'vindicated': [
    '紀錄可以查，{quests}那隊我投反對，後來確實出了失敗牌。',
    '{quests}我投的是反對，結果那隊有失敗牌。',
    '對一下{quests}：我反對，那隊後來出了失敗牌。',
  ],
  'mistaken': [
    '{quests}我投了贊成，結果有失敗牌，那一票是錯的，我會重新算那幾位。',
    '修正一下：{quests}我讓那隊過了，後來出了失敗牌，那隊成員要重新排序。',
    '{quests}那一票我判斷錯了，有失敗牌，數據要更新。',
  ],
  'doubted': [
    '{quests}那隊成功了，當時只有{who}投反對。{first}，你那票的根據是什麼？',
    '對照{quests}：隊伍乾淨，反對票只有{who}。{first}，可以說明一下嗎？',
    '{quests}零失敗牌，但{who}投了反對，{first}，你當時看的是哪一筆紀錄？',
  ],
  'pair': [
    '我對了票：{a}和{b}到現在{n}次有分歧的投票全部一致，這兩位我會一起看。',
    '{n}次有人反對的提案，{a}跟{b}一次都沒分開，這個機率不高。',
    '統計一下，{a}和{b}在{n}次分歧的投票裡完全同步。',
  ],
  'duo': [
    '{quests}只有我和{who}兩個人，失敗牌不是我出的，那就只能是他。',
    '{quests}隊上兩人，我出成功，失敗牌只剩{who}一個來源。',
    '{quests}的組合是我和{who}，我那張是成功，結論很明確。',
  ],
  'duoSeen': [
    '{quests}只有{who}兩個人出任務就有失敗牌，壞人至少有一個在裡面。',
    '{who}的{quests}是兩人隊，有失敗牌，這兩位不能同時上隊。',
    '紀錄上{quests}只有{who}，結果有失敗牌，範圍就是這兩個人。',
  ],
  'claimOppose': [
    '{holder}跳派西維爾，指{who}是莫甘娜。在紀錄分清楚前，有{who}的隊我不跟，反對。',
    '{holder}點名的{who}在隊上，這筆風險我不接受，反對。',
    '{who}被{holder}指為莫甘娜，還沒驗證，這隊我投反對。',
  ],
  'claimApprove': [
    '{holder}點名的{who}不在這隊，就紀錄來看可以接受，贊成。',
    '這隊排除了{holder}指的{who}，沒有其他疑點，我贊成。',
    '{who}被{holder}點過名，名單上沒有他，這隊可以過。',
  ],
  'ladyOppose': [
    '{holder}用湖中女神查到{who}是邪惡，這隊有{who}，反對。',
    '{who}被{holder}查出邪惡陣營，還在名單上，我不跟。',
    '女神紀錄上{who}是邪惡，這隊帶了他，這票反對。',
  ],
  'ladyApprove': [
    '{holder}查出{who}是邪惡，這隊沒有他，可以接受。',
    '{who}在女神紀錄上是邪惡，這隊沒放他，贊成。',
    '這隊排除了{holder}查到的{who}，我投贊成。',
  ],
  'ladyGood': [
    '{holder}說查過{who}是正義，前提是{holder}說的是真話，這隊我先贊成。',
    '{who}有{holder}的女神紀錄背書，可信度看{holder}，這隊我接受。',
    '照{holder}的查驗，{who}是正義，這隊我投贊成。',
  ],
  'ladyMe': [
    '{holder}說查到我是邪惡，這不符合事實。要嘛看錯要嘛說謊，請對照我的出牌紀錄。',
    '{holder}的女神結果說我是壞人？我不接受，{holder}自己的陣營也要一起算。',
    '我的紀錄可以查，{holder}說我是邪惡，對不上。',
  ],
};

// 米亞：很會演，表情和語氣都很豐富。
const miaPoints = <String, List<String>>{
  'dropped': [
    '終於把{who}換掉了！{quests}出失敗牌時{him}在隊上耶，少了{him}我安心多了，贊成！',
    '這次沒有{who}，太好了，{quests}那張失敗牌我還記得清清楚楚，這隊我支持！',
    '{who}待過{quests}出事的隊，這次不在名單裡，呼，那我可以接受，贊成。',
  ],
  'clean': [
    '你們看，{who}{when}出任務都沒有失敗牌，乾乾淨淨的，這隊我贊成！',
    '{who}{when}的紀錄漂亮得很，我沒什麼好擋的，過！',
    '哇，{who}{when}都沒出事，這組我真的放心，贊成。',
  ],
  'cleanFresh': [
    '{who}{when}都沒有失敗牌，{fresh}還沒出過任務，一起去剛好看看真面目，我贊成！',
    '{who}{when}乾淨，{fresh}還是個謎，讓他們去，結果就揭曉了，支持！',
    '{who}{when}沒事，{fresh}還沒上過場，好期待喔，這隊我過。',
  ],
  'risk': [
    '{who}待過{quests}出失敗牌的隊，我可沒忘喔；不過那隊不只他，這次我願意再給一次機會。',
    '我知道{quests}{who}在隊上，可是光這樣還不能定罪，這隊我先過。',
    '{quests}的事{who}我記著呢，但證據還不夠，好吧，這隊我贊成。',
  ],
  'member': [
    '天啊，這隊有{who}！{quests}出失敗牌時他就在隊上，沒說清楚前我不要，反對！',
    '{who}待過{quests}出事的隊，又上隊？不行不行，我過不去。',
    '{quests}那張失敗牌都沒人交代，{who}又在名單上，這隊我反對。',
  ],
  'overlap': [
    '又是{who}？{quests}就是這組人出了失敗牌耶！原班人馬再來一次？我反對！',
    '{who}{quests}一起出任務就出事，現在又放一起，我真的不行，反對。',
    '等一下，{quests}出事的組合又回來了，{who}都在，這隊我擋！',
  ],
  'leftOut': [
    '{who}{quests}出任務都沒有失敗牌耶，竟然沒被帶，反而帶了沒出過任務的{fresh}？我真的想不通，反對！',
    '有成功紀錄的{who}被冷落，換上{fresh}？這換法太奇怪了，我不接受。',
    '{who}{quests}都那麼乾淨卻被晾在外面，帶{fresh}？不行，這隊不過。',
  ],
  'outside': [
    '這隊沒有我耶！裡面的人我一個都沒辦法保證，我想換一組。',
    '我被排除在外了，我只能確定自己啊，這票反對！',
    '名單上沒有一個我敢掛保證的，唉，先反對吧。',
  ],
  'vindicated': [
    '你們看！{quests}那隊我投反對，結果真的出了失敗牌！',
    '{quests}我就覺得不對勁，果然有失敗牌吧！',
    '我早就說了，{quests}那隊有問題，失敗牌就出來了。',
  ],
  'mistaken': [
    '唉，{quests}那隊我投了贊成，結果有失敗牌，我真的看走眼了。',
    '我得認錯，{quests}我讓那隊過了，後來出了失敗牌，好心痛，那幾位我要重看。',
    '{quests}那一票我被騙了，有失敗牌耶，我要重新想。',
  ],
  'doubted': [
    '{quests}那隊明明成功了，當時只有{who}投反對。{first}，你那時在擔心什麼啊？',
    '回頭看{quests}，隊伍好好的，{who}卻反對，好奇怪喔。{first}，說說看嘛？',
    '{quests}那隊乾乾淨淨，就{who}反對，{first}，你那時是看到什麼了？',
  ],
  'pair': [
    '我發現一件事！{a}和{b}到現在{n}次有分歧的投票都投得一模一樣！',
    '{n}次有人反對的提案，{a}跟{b}從來沒分開過耶，好默契喔。',
    '你們有沒有注意到，{a}和{b}在{n}次分歧的票裡永遠同一邊？',
  ],
  'duo': [
    '{quests}只有我和{who}兩個人耶！失敗牌不是我出的，那就只能是他了！',
    '{quests}就我跟{who}，我出的是成功，剩下那張是誰的，大家心裡有數吧。',
    '我發誓{quests}我出成功，那次只有{who}跟我啊。',
  ],
  'duoSeen': [
    '{quests}只有{who}兩個人就有失敗牌，裡面至少一個是壞人！',
    '{who}兩個人的{quests}出事了，這兩位我絕對不會一起放。',
    '{quests}就兩個人還有失敗牌，{who}之中一定有一位有問題。',
  ],
  'claimOppose': [
    '{holder}都跳派西維爾指{who}是莫甘娜了，這隊還帶{who}？我不跟，反對！',
    '{who}被{holder}點名耶，還放在隊上，我真的不敢，反對。',
    '天啊，{holder}說{who}是莫甘娜，這隊有他，不行。',
  ],
  'claimApprove': [
    '{holder}點名的{who}不在這隊，好，我可以接受！',
    '這隊避開了{holder}懷疑的{who}，我安心多了，贊成。',
    '{who}被{holder}點過名，這隊沒有他，那我過！',
  ],
  'ladyOppose': [
    '{holder}用女神查到{who}是邪惡耶！這隊有{who}，我不跟，反對！',
    '{who}都被{holder}查出邪惡了，還在隊上？反對！',
    '女神說{who}是邪惡，這隊竟然還帶他，我不行。',
  ],
  'ladyApprove': [
    '{holder}查出{who}是邪惡，這隊沒有他，太好了，可以接受。',
    '{who}被女神查成邪惡，這隊沒放他，我贊成！',
    '還好這隊沒有{who}，{holder}說他是邪惡呢，過。',
  ],
  'ladyGood': [
    '{holder}說查過{who}是正義！雖然要信{holder}啦，這隊我比較放心，贊成。',
    '{who}有{holder}的女神背書耶，這隊我先接受。',
    '照{holder}說的，{who}是正義，有他在我好安心，贊成！',
  ],
  'ladyMe': [
    '什麼？{holder}說查到我是邪惡？我不認！要嘛看錯要嘛說謊，大家看我的出牌！',
    '{holder}的女神說我是壞人？太扯了吧，{holder}自己是哪一邊，大家想一想！',
    '我？邪惡？{holder}，你這樣說我真的很受傷，請大家看紀錄。',
  ],
};

// 阿凱：講話直接，懷疑誰就當面點名。
const kaiPoints = <String, List<String>>{
  'dropped': [
    '{who}在{quests}出失敗牌的隊上，這次沒帶{him}，對了，這隊我贊成。',
    '換掉{who}是對的，{quests}那張失敗牌還沒算清，這隊我過。',
    '沒有{who}就行，{quests}出事時{him}在隊上，這隊我支持。',
  ],
  'clean': [
    '{who}{when}出任務沒有失敗牌，沒什麼好擋的，贊成。',
    '{who}{when}都乾淨，這隊我直接過。',
    '紀錄擺在那，{who}{when}沒出事，贊成。',
  ],
  'cleanFresh': [
    '{who}{when}沒有失敗牌，{fresh}還沒出過任務，去了就知道，贊成。',
    '{who}{when}乾淨，{fresh}該出去證明一下了，這隊我過。',
    '{who}{when}都沒事，{fresh}讓他們去試，我贊成。',
  ],
  'risk': [
    '{who}，你待過{quests}出失敗牌的隊，我記著；但那隊不只你，這次先過。',
    '{quests}{who}在隊上，我還定不了，這隊先讓它走。',
    '我沒忘{who}在{quests}的隊上，只是證據不夠，這次贊成。',
  ],
  'member': [
    '這隊有{who}。{quests}出失敗牌時他在隊上，沒說清楚前我不帶他，反對。',
    '{who}，你待過{quests}出事的隊，又上隊，我不跟。',
    '{quests}的失敗牌沒人交代，{who}又在隊上，反對。',
  ],
  'overlap': [
    '{who}又放一起？{quests}就是這組出了失敗牌，反對。',
    '{who}{quests}一起出任務就出事，同一批人我不讓它過。',
    '{quests}出事的組合，{who}都在，這隊我擋。',
  ],
  'leftOut': [
    '{who}{quests}出任務沒有失敗牌卻沒被帶，反而帶了沒出過任務的{fresh}？隊長，這換法我不接受，反對。',
    '有成功紀錄的{who}不帶，帶{fresh}？說不過去，這隊不過。',
    '{who}{quests}乾淨卻被拿掉，換{fresh}，我反對。',
  ],
  'outside': [
    '這隊沒有我，裡面的人我一個都不保證，反對。',
    '我只信得過自己，隊上沒有我，這票反對。',
    '名單上沒有我能擔保的人，換一組。',
  ],
  'vindicated': [
    '{quests}那隊我投反對，結果真的有失敗牌。',
    '{quests}我擋了，事實證明擋對了。',
    '{quests}我反對的那隊，出了失敗牌，記住這點。',
  ],
  'mistaken': [
    '{quests}那隊我投了贊成，結果有失敗牌，我看錯了，那幾個人我要重看。',
    '我認，{quests}我讓那隊過了，出了失敗牌，這筆帳我會算清楚。',
    '{quests}那一票我錯了，那隊的人我一個一個重新看。',
  ],
  'doubted': [
    '{quests}那隊成功了，當時只有{who}投反對。{first}，你那時在擔心什麼？',
    '{first}，{quests}隊伍沒問題，{who}卻反對，給個理由。',
    '{quests}乾淨的隊，反對的只有{who}，{first}，說清楚。',
  ],
  'pair': [
    '{a}和{b}，你們{n}次有分歧的投票全投一樣，我會把你們放在一起看。',
    '{n}次有人反對的提案，{a}跟{b}沒有一次分開，這不是巧合。',
    '我直說，{a}和{b}在{n}次分歧的票裡完全綁在一起。',
  ],
  'duo': [
    '{quests}只有我和{who}，失敗牌不是我出的，那就是你，{who}。',
    '{quests}就我跟{who}，我出成功，剩下那張是誰的很清楚。',
    '{who}，{quests}只有我們兩個，我出的是成功，你解釋一下。',
  ],
  'duoSeen': [
    '{quests}只有{who}兩個人就有失敗牌，至少一個是壞人。',
    '{who}，你們兩個的{quests}出了失敗牌，我不會讓你們同隊。',
    '{quests}兩個人的隊有失敗牌，{who}裡面一定有一個。',
  ],
  'claimOppose': [
    '{holder}跳派西說{who}是莫甘娜，這隊還帶{who}，我不跟，反對。',
    '{who}被{holder}點名了，在隊上我就反對。',
    '{holder}指了{who}，沒分清楚前，有他的隊我一律反對。',
  ],
  'claimApprove': [
    '{holder}點名的{who}不在這隊，可以，贊成。',
    '沒有{who}，{holder}懷疑的人避開了，這隊我過。',
    '這隊沒帶{who}，那就沒問題，贊成。',
  ],
  'ladyOppose': [
    '{holder}女神查到{who}是邪惡，這隊有他，反對。',
    '{who}被查出邪惡還上隊？不行，反對。',
    '{who}，女神說你是邪惡，這隊有你我不跟。',
  ],
  'ladyApprove': [
    '{holder}查出{who}是邪惡，這隊沒有他，可以。',
    '{who}被女神查成邪惡，這隊沒放他，贊成。',
    '沒有{who}就好，這隊我過。',
  ],
  'ladyGood': [
    '{holder}說查過{who}是正義，前提是{holder}沒說謊，這隊我先贊成。',
    '{who}有{holder}的女神背書，這隊我過。',
    '照{holder}的查驗{who}是正義，這隊我贊成。',
  ],
  'ladyMe': [
    '{holder}說我是邪惡？我不認。要嘛看錯要嘛說謊，對我的出牌就知道。',
    '{holder}，你說我是壞人，那你自己是哪邊的？大家想想。',
    '我不是邪惡，{holder}在說謊，紀錄擺在那。',
  ],
};

// 蓉蓉：話不多，開口通常有憑有據，句子很短。
const rongPoints = <String, List<String>>{
  'dropped': [
    '{who}在{quests}出事的隊上。這次沒帶{him}。贊成。',
    '少了{who}。{quests}還沒算清。這隊可以。',
    '{quests}有{who}。這次不在。我過。',
  ],
  'clean': [
    '{who}{when}沒有失敗牌。贊成。',
    '{who}{when}乾淨。這隊可以。',
    '{who}{when}沒出事。我過。',
  ],
  'cleanFresh': [
    '{who}{when}乾淨。{fresh}還沒出過任務。去看看。贊成。',
    '{who}{when}沒事。{fresh}沒紀錄。可以試。',
    '{who}{when}沒有失敗牌。{fresh}該去了。我過。',
  ],
  'risk': [
    '{who}在{quests}的隊上。但不只他。這次先過。',
    '{quests}有{who}。不夠定他。贊成。',
    '{who}，{quests}，我記著。證據不夠。先過。',
  ],
  'member': [
    '有{who}。{quests}出事時他在。反對。',
    '{who}待過{quests}的隊。又上。我不跟。',
    '{quests}沒交代。{who}又在。反對。',
  ],
  'overlap': [
    '{who}。{quests}同一組。有失敗牌。反對。',
    '{quests}的原班人馬，{who}。我不贊成。',
    '{who}又一起。{quests}出過事。擋。',
  ],
  'leftOut': [
    '{who}{quests}沒有失敗牌。沒被帶。換了{fresh}。不合理。反對。',
    '有紀錄的{who}不帶。帶沒紀錄的{fresh}。我不接受。',
    '{who}{quests}乾淨。{fresh}沒紀錄。這換法不行。反對。',
  ],
  'outside': [
    '我不在隊上。沒人能保證。反對。',
    '沒有我。我只確定自己。反對。',
    '名單上沒人我能擔保。換一組。',
  ],
  'vindicated': [
    '{quests}我反對。後來有失敗牌。',
    '{quests}，我擋過。擋對了。',
    '{quests}那隊，我反對的。出事了。',
  ],
  'mistaken': [
    '{quests}我贊成。有失敗牌。我錯了。',
    '{quests}那票看錯。要重看那幾位。',
    '{quests}我讓它過。出事了。重算。',
  ],
  'doubted': [
    '{quests}成功了。只有{who}反對。{first}，為什麼？',
    '{quests}沒事。{who}反對。{first}，理由？',
    '{first}，{quests}那票。你在擔心什麼？只有{who}反對。',
  ],
  'pair': [
    '{a}和{b}。{n}次分歧的票。全一樣。',
    '{n}次有人反對。{a}、{b}沒分開過。',
    '{a}跟{b}，{n}次同一邊。記下了。',
  ],
  'duo': [
    '{quests}只有我和{who}。不是我。是他。',
    '{quests}，我跟{who}。我出成功。很清楚。',
    '{quests}兩個人。我成功。剩{who}。',
  ],
  'duoSeen': [
    '{quests}只有{who}。有失敗牌。至少一個。',
    '{who}，{quests}兩人隊。不會同時放。',
    '{quests}，{who}兩個。有一個是壞人。',
  ],
  'claimOppose': [
    '{holder}說{who}是莫甘娜。{who}在隊上。反對。',
    '{who}被{holder}點名。我不跟。',
    '{holder}指{who}。沒分清楚。反對。',
  ],
  'claimApprove': [
    '{holder}點的{who}不在。可以。',
    '沒有{who}。贊成。',
    '避開了{holder}說的{who}。我過。',
  ],
  'ladyOppose': [
    '{holder}查{who}，邪惡。{who}在隊上。反對。',
    '女神說{who}邪惡。這隊有他。不跟。',
    '{who}查出邪惡。反對。',
  ],
  'ladyApprove': [
    '{holder}查{who}邪惡。這隊沒有他。可以。',
    '沒有{who}。贊成。',
    '{who}被查出邪惡。不在隊上。我過。',
  ],
  'ladyGood': [
    '{holder}說{who}是正義。信{holder}的話。贊成。',
    '{who}有{holder}背書。這隊可以。',
    '照{holder}，{who}正義。贊成。',
  ],
  'ladyMe': [
    '{holder}說我邪惡。不對。看我的出牌。',
    '我不是邪惡。{holder}，你是哪邊的？',
    '{holder}看錯或說謊。紀錄在那。',
  ],
};

// 大衛：笑笑的，愛開玩笑，氣氛輕鬆。
const weiPoints = <String, List<String>>{
  'dropped': [
    '這次把{who}請下車了，{quests}出失敗牌時{him}在隊上嘛，少了{him}我放心多了，贊成。',
    '{who}在{quests}的隊上出過事，這次休息一下也好，這隊我過，哈。',
    '沒有{who}，{quests}那張失敗牌我們之後再算，這隊我支持。',
  ],
  'clean': [
    '{who}{when}出任務都沒有失敗牌，乾淨得跟剛洗過一樣，贊成。',
    '{who}{when}紀錄漂亮，我沒理由擋，過啦。',
    '看{who}{when}都沒出事，這隊我放心，贊成，哈哈。',
  ],
  'cleanFresh': [
    '{who}{when}沒有失敗牌，{fresh}還沒出過任務，新人也該去見見世面，贊成。',
    '{who}{when}乾淨，{fresh}還是新面孔，一起去剛好，我過。',
    '{who}{when}沒事，{fresh}還沒上場，給他們個機會嘛，贊成。',
  ],
  'risk': [
    '{who}待過{quests}出失敗牌的隊，我記在小本本上了；不過那隊不只他，這次先放行。',
    '{quests}{who}在隊上沒錯，但光這樣不能判刑啦，這隊我贊成。',
    '{who}，{quests}的事我還記得喔，不過先給你一次機會，這隊我過。',
  ],
  'member': [
    '這隊有{who}耶，{quests}出失敗牌時他就在，說清楚之前，我先不給他上車，反對。',
    '{who}待過{quests}出事的隊，又上隊？這個我笑不出來，反對。',
    '{quests}那張失敗牌還沒破案，{who}又來了，這隊我不跟。',
  ],
  'overlap': [
    '{who}又同隊？{quests}這組人就出過失敗牌，重播我不想看，反對。',
    '{who}{quests}一起出任務就出事，又湊一起，這隊我擋，哈。',
    '{quests}出事的原班人馬回來了，{who}都在，我反對。',
  ],
  'leftOut': [
    '{who}{quests}出任務沒有失敗牌，這次卻坐冷板凳，反而帶了沒出過任務的{fresh}？我看不懂，反對。',
    '有好紀錄的{who}被晾著，換{fresh}上場？這安排太幽默了，我不接受。',
    '{who}{quests}都乾淨卻沒上隊，{fresh}一筆紀錄都沒有，這隊不過。',
  ],
  'outside': [
    '這隊沒有我，裡面的人我一個都保證不了，換一組吧。',
    '我被留在家裡了，我只能確定自己啦，這票反對。',
    '名單上沒有我敢擔保的人，先反對，哈。',
  ],
  'vindicated': [
    '{quests}那隊我投了反對，結果真的有失敗牌，我是不是很準？',
    '{quests}我擋的那隊，後來果然出事了。',
    '{quests}那票我反對，事後證明我沒亂投，哈。',
  ],
  'mistaken': [
    '{quests}那隊我投了贊成，結果有失敗牌，好啦，我被騙了，那幾位我重看。',
    '先自首：{quests}我讓那隊過了，後來出了失敗牌，我得重新看那幾個人。',
    '{quests}那一票算我的，有失敗牌，下次我會看仔細一點。',
  ],
  'doubted': [
    '{quests}那隊成功了，當時只有{who}投反對。{first}，你那時在怕什麼啊？',
    '回頭看{quests}，隊伍好好的，{who}卻反對，{first}，說來聽聽？',
    '{quests}是乾淨的，就{who}反對，{first}，你那時是第六感嗎？',
  ],
  'pair': [
    '{a}和{b}到現在{n}次有分歧的投票都投一樣，你們是不是事先套好了？哈，我會一起看。',
    '{n}次有人反對的提案，{a}跟{b}一次都沒分開，感情真好。',
    '{a}和{b}在{n}次分歧的票都同一邊，這默契我記下了。',
  ],
  'duo': [
    '{quests}只有我和{who}兩個人，失敗牌不是我出的，那就只能是他了，不好意思啦。',
    '{quests}就我跟{who}，我出的是成功，剩下那張是誰的，不用猜了吧。',
    '{quests}只有兩個人，我出成功，{who}，換你說了。',
  ],
  'duoSeen': [
    '{quests}只有{who}兩個人就有失敗牌，裡面至少一個是壞人。',
    '{who}兩個人的{quests}出事了，這兩位我不會讓他們同車。',
    '{quests}兩人隊有失敗牌，{who}之中有一位要解釋。',
  ],
  'claimOppose': [
    '{holder}跳派西說{who}是莫甘娜，這隊還帶{who}，我先不跟，反對。',
    '{who}被{holder}點名了，這個時候帶他，我不敢，反對。',
    '{holder}指{who}是莫甘娜，有他在這隊我不過。',
  ],
  'claimApprove': [
    '{holder}點名的{who}不在這隊，那我可以接受。',
    '這隊避開了{holder}懷疑的{who}，我放心，贊成。',
    '沒有{who}，{holder}應該也沒意見吧，這隊我過。',
  ],
  'ladyOppose': [
    '{holder}用女神查到{who}是邪惡，這隊有他，我不跟，反對。',
    '{who}被查出邪惡還上隊，這太刺激了，我反對。',
    '女神都說{who}是邪惡了，這隊有他不行。',
  ],
  'ladyApprove': [
    '{holder}查出{who}是邪惡，這隊沒有他，可以接受。',
    '{who}被女神查成邪惡，這隊沒放他，我贊成。',
    '還好沒帶{who}，這隊我過。',
  ],
  'ladyGood': [
    '{holder}說查過{who}是正義，雖然要信{holder}，這隊我先贊成。',
    '{who}有{holder}的女神蓋章，這隊我接受。',
    '照{holder}說的{who}是正義，有他在我安心，贊成。',
  ],
  'ladyMe': [
    '{holder}說查到我是邪惡？我不認喔，要嘛看錯要嘛說謊，看我的出牌就知道。',
    '我是壞人？{holder}你這玩笑開大了，你自己是哪邊的？',
    '{holder}的女神可能壞掉了，我不是邪惡，請大家看紀錄。',
  ],
};

// 小虎：容易被說服，也容易衝動。
const huPoints = <String, List<String>>{
  'dropped': [
    '{who}待過{quests}出失敗牌的隊，這次沒有{him}，好，我贊成！',
    '換掉{who}了！{quests}那張失敗牌還沒算清，少了{him}就行，我過！',
    '沒有{who}我就沒問題，{quests}出事時{him}在嘛，這隊贊成。',
  ],
  'clean': [
    '{who}{when}出任務都沒有失敗牌，衝了，贊成！',
    '{who}{when}都乾淨，這隊我過！',
    '{who}{when}沒出事，好，讓它走！',
  ],
  'cleanFresh': [
    '{who}{when}沒有失敗牌，{fresh}還沒出過任務，一起去看看，贊成！',
    '{who}{when}乾淨，{fresh}也該去了，這隊我過！',
    '{who}{when}沒事，{fresh}去試試看，衝！',
  ],
  'risk': [
    '{who}待過{quests}出失敗牌的隊……但那隊不只他嘛，好吧，這次我先過。',
    '{quests}{who}在隊上，可是說不定不是他，這隊我贊成。',
    '我知道{who}在{quests}的隊上啦，不過我願意再信一次，過。',
  ],
  'member': [
    '這隊有{who}！{quests}出失敗牌時他就在隊上，我不要，反對！',
    '{who}待過{quests}出事的隊，又上？不行，我反對！',
    '{quests}的失敗牌都沒人交代，{who}又在，這隊不過！',
  ],
  'overlap': [
    '又是{who}？{quests}這組就出了失敗牌，我反對！',
    '{who}{quests}一起出任務就出事，還放一起？不行！',
    '{quests}出事的組合，{who}全在，這隊我擋！',
  ],
  'leftOut': [
    '{who}{quests}出任務都沒有失敗牌，竟然沒帶？反而帶沒出過任務的{fresh}，我不服，反對！',
    '有成功紀錄的{who}不上，換{fresh}？這不對啦，我不接受！',
    '{who}{quests}都乾淨卻被拿掉，帶{fresh}幹嘛，不過！',
  ],
  'outside': [
    '這隊沒有我！裡面的人我沒辦法保證，反對！',
    '我不在隊上，我只確定我自己，這票反對。',
    '名單上沒有我能擔保的人，換一組啦！',
  ],
  'vindicated': [
    '{quests}那隊我投反對，結果真的有失敗牌！',
    '看吧，{quests}我擋那隊是對的！',
    '{quests}我反對的那隊果然出事了！',
  ],
  'mistaken': [
    '{quests}那隊我投了贊成，結果有失敗牌，可惡，我被騙了，那幾個我要重看。',
    '{quests}我太衝了，讓那隊過了，後來出了失敗牌，我錯了。',
    '{quests}那一票我後悔了，有失敗牌，那隊的人要重新看。',
  ],
  'doubted': [
    '{quests}那隊成功了耶，只有{who}投反對！{first}，你那時在怕什麼？',
    '{quests}隊伍沒事，{who}卻反對，{first}，為什麼啊？',
    '{quests}是好的，反對的就{who}，{first}，你說說看！',
  ],
  'pair': [
    '{a}和{b}到現在{n}次有分歧的投票都投一樣！這兩個一定有關係！',
    '{n}次有人反對的提案，{a}跟{b}都沒分開過，我要一起看！',
    '{a}和{b}在{n}次分歧的票都同一邊，太可疑了！',
  ],
  'duo': [
    '{quests}只有我和{who}兩個人，失敗牌不是我出的，那就是他！',
    '{quests}就我跟{who}，我出成功，剩下那張就是{who}的！',
    '{quests}只有兩個人，我很確定我出成功，{who}你說！',
  ],
  'duoSeen': [
    '{quests}只有{who}兩個人就有失敗牌，至少有一個壞人！',
    '{who}兩個人的{quests}出事了，這兩個不能一起上！',
    '{quests}兩人隊有失敗牌，{who}裡面一定有一個！',
  ],
  'claimOppose': [
    '{holder}都跳派西說{who}是莫甘娜了！這隊還有{who}，我反對！',
    '{who}被{holder}點名了，還在隊上？不跟！',
    '{holder}說{who}是莫甘娜，那有他的隊我不要！',
  ],
  'claimApprove': [
    '{holder}點名的{who}不在這隊，好，贊成！',
    '沒有{who}，這隊我過！',
    '避開了{holder}說的{who}，可以，衝！',
  ],
  'ladyOppose': [
    '{holder}女神查到{who}是邪惡！這隊有他，反對！',
    '{who}被查出邪惡了還上隊？不行！',
    '女神都說{who}是邪惡，這隊有他我不跟！',
  ],
  'ladyApprove': [
    '{holder}查出{who}是邪惡，這隊沒有他，好！',
    '{who}被女神查成邪惡，沒放他，贊成！',
    '沒有{who}就好，這隊我過！',
  ],
  'ladyGood': [
    '{holder}說查過{who}是正義，我信，這隊贊成！',
    '{who}有{holder}的女神背書，那我放心，過！',
    '照{holder}說的{who}是正義，有他就好，贊成！',
  ],
  'ladyMe': [
    '什麼？{holder}說我是邪惡？我不是！要嘛看錯要嘛說謊，看我的出牌啊！',
    '{holder}說我是壞人？氣死我了，{holder}你自己才可疑吧！',
    '我不是邪惡！{holder}亂講，大家看紀錄！',
  ],
};

const personaPoints = <String, Map<String, List<String>>>{
  'chen': chenPoints,
  'yu': yuPoints,
  'pei': peiPoints,
  'zhe': zhePoints,
  'mia': miaPoints,
  'kai': kaiPoints,
  'rong': rongPoints,
  'wei': weiPoints,
  'hu': huPoints,
};
