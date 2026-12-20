/// Bundled step-by-step cooking manuals for all popular & simple Uzbek dishes.
/// Enriches dish details, meal plan items, and Kundalik suggestions whenever the
/// backend omits steps or only provides generic placeholder steps.
abstract final class CookingManuals {
  static const Map<String, List<String>> _stepsBySlug = {
    'choyxona-palov': [
      "Mol go'shtini kubik qilib, piyozni yupqa yarim halqa, sariq sabzini somoncha to'g'rang.",
      "Qozonda yog'ni qizdirib, piyozni tilla rangga kirguncha, so'ng go'shtni qizarguncha qovuring.",
      "Sabzini solib 10 daqiqa yumshating, suv quyib zira va tuz bilan 25–30 daqiqa zirvak qaynating.",
      "Yuvilgan guruchni tekis yoyib, 1 sm ustidan qaynoq suv quying va suv tortilgach 20 daqiqa past olovda damlang.",
    ],
    'tovuq-palov-yengil': [
      "Tovuq ko'kragini mayda bo'laklarga bo'ling, sabzini somoncha, piyozni mayda to'g'rang.",
      "Ozroq o'simlik yog'ida piyoz va tovuqni yengil qovurib, sabzini qo'shing.",
      "Ozgina suv quyib 12 daqiqa past olovda pishiring va tuzini rostlang.",
      "Yuvilgan lazer guruchni solib, suv shimilgach 15 daqiqa bug'da damlang.",
    ],
    'samarqand-zigir-osh': [
      "Noxatni kamida 4 soat oldin iviting; sabzini uzun somoncha to'g'rang.",
      "Qozonda zig'ir yog'ini qizdirib piyoz va go'shtni qovuring, ustidan sabzi va ivitilgan noxatni qatlamlab soling.",
      "Qaynoq suv quyib 35 daqiqa zirvak qaynating (aralashtirmasdan).",
      "Guruchni ustki qatlamga solib suv shimilgach 20 daqiqa damlang va qatlamlab suzing.",
    ],
    'goshtli-manti': [
      "Un, suv va tuzdan o'rtacha qattiqlikdagi xamir qorib 20 daqiqa tindiring.",
      "Mayda to'g'ralgan yog'siz mol go'shti, ko'p piyoz, zira va tuzni aralashtirib qiymani tayyorlang.",
      "Xamirni yupqa yoyib kvadratlarga kesing, qiyma solib manti tuging.",
      "Yog'langan mantiqasqonda qaynab turgan suv ustida 40–45 daqiqa bug'da pishiring.",
    ],
    'qovoqli-manti': [
      "Xamir qorib tindiring; qovoq va piyozni mayda kubik qilib tuz va ozgina yog' bilan aralashtiring.",
      "Xamirni yupqa yoyib bo'laklarga bo'ling va qovoqli nachinka solib tuging.",
      "Mantiqasqon listlarini yengil yog'lab, mantilarni joylashtiring.",
      "Bug'da 30–35 daqiqa pishiring; issiq holda qatiq yoki ko'kat bilan dasturxonga torting.",
    ],
    'dimlama': [
      "Go'shtni bo'laklang; kartoshka, karam, sabzi, pomidor va piyozni yirik bo'laklarga to'g'rang.",
      "Qozon tagiga go'sht va piyozni, ustidan navbat bilan sabzi, pomidor, kartoshka va karam barglarini tering.",
      "Har qatlamga ozgina tuz va zira sepib, qopqoqni zich yoping (suv qo'shish shart emas).",
      "Kuchli olovda 5 daqiqa, so'ng eng past olovda 50–55 daqiqa o'z sharbatida dimlang.",
    ],
    'qozon-kabob': [
      "Go'shtni yirik bo'laklarga kesib tuz va zira bilan 20 daqiqa marinadlang.",
      "Qozonda yog'ni qizdirib archilgan butun yoki yarim kartoshkalarni qizarguncha qovurib oling.",
      "Shu qozonda go'shtni yuqori olovda qizartirib qovuring, so'ng kartoshkani ustiga qo'ying.",
      "Ozgina suv quyib qopqoqni yoping va past olovda 30 daqiqa yumshaguncha pishiring.",
    ],
    'tovuq-shashlik': [
      "Tovuq ko'kragini teng kubiklarga kesib, qirg'ichlangan piyoz, limon sharbati va tuz bilan 30 daqiqa marinadlang.",
      "Tovuq bo'laklarini sixlarga zichmas holda tizing.",
      "Qo'rda yoki grilda har tomonini aylantirib 12–15 daqiqa qizarguncha pishiring.",
      "Yangi sabzavotlar va ko'katlar bilan issiq holda torting.",
    ],
    'mol-goshtli-shashlik': [
      "Yog'siz mol go'shtini bir xil bo'laklarga kesib, piyoz halqalari, zira va kashnich bilan kamida 1 soat marinadlang.",
      "Bo'laklarni sixlarga tortib, ortiqcha piyozini tozalang.",
      "O'rtacha qizigan qo'r ustida muntazam aylantirib 15–18 daqiqa pishiring (quritib yubormang).",
      "Yupqa piyoz va achichuk bilan dasturxonga qo'ying.",
    ],
    'qiyma-shashlik': [
      "Qo'y go'shti qiymasiga mayda to'g'ralgan piyoz, zira va tuz qo'shib 8–10 daqiqa yaxshilab urib aralashtiring.",
      "Qiymani 30 daqiqa muzlatgichda tindiring.",
      "Nam qo'l bilan keng sixlarga uzunchoq shaklda zichlab yopishtiring.",
      "Issiq qo'r ustida tez-tez aylantirib 10–12 daqiqa pishiring.",
    ],
    'norin': [
      "Mol go'shtini tuzli suvda yumshaguncha 1,5 soat qaynatib, sovuting.",
      "Xamirni juda yupqa yoyib qaynatib oling, har varag'iga ozgina yog' surtib sovuting va mayda somoncha kesing.",
      "Sovutilgan go'shtni ham ingichka somoncha qilib to'g'rang.",
      "Xamir va go'shtni mayda piyoz va murch bilan aralashtirib, ustiga zira sepib torting.",
    ],
    'xonim': [
      "Yupqa xamir yoyib, ustiga mayda kubik to'g'ralgan kartoshka, piyoz va go'sht qatlamini tekis yoying.",
      "Xamirni rulet shaklida zich o'rab, chetlarini yopishtiring.",
      "Mantiqasqon listiga aylana shaklida joylashtiring.",
      "Qaynayotgan suv ustida 35–40 daqiqa bug'da pishiring; pomidorli sous yoki qatiq bilan bering.",
    ],
    'qaynatma-chuchvara': [
      "Tindirgan xamirdan yupqa yoyma qilib mayda kvadratlar kesing.",
      "Qiyma va mayda piyozdan nachinka solib, chuchvaralarni barmoq uchida tuging.",
      "Qaynab turgan tuzli suvga solib, suzib chiqqach yana 5–6 daqiqa pishiring.",
      "Kosa yoki likopchada qatiq va mayda shivit bilan dasturxonga torting.",
    ],
    'tuxum-barak-xorazm': [
      "Xamirni kvadratlarga kesib, chetlarini uch tomonlama yopishtirib xaltacha (cho'ntak) shaklini bering.",
      "Tuxum, sut, ozgina yog' va tuzni ko'pirtirib suyuq nachinka tayyorlang.",
      "Har barak ichiga qoshiqda tuxum aralashmasidan quyib og'zini tez yoping.",
      "Qaynayotgan tuzli suvga solib 5–7 daqiqa pishiring va qatiq bilan torting.",
    ],
    'shivit-oshi-xorazm': [
      "Shivit (ukrop) ko'katini maydalab suv bilan blenderda ezib yashil sharbat oling.",
      "Shu yashil sharbat va undan xamir qorib yupqa lag'mon kesing.",
      "Alohida idishda go'sht, kartoshka va piyozdan yengil qayla (podliva) tayyorlang.",
      "Lag'monni qaynatib suzing, ustidan qayla va qatiq solib aralashtiring.",
    ],
    'gumma-xorazm': [
      "Yumshoq xamir qorib 20 daqiqa oshiring; go'sht va piyozli qiymani qovurib sovuting.",
      "Xamirni kichik zuvalachalarga bo'lib yoyib, o'rtasiga qiyma solib yarim oy shaklida yoping.",
      "Tovada ozroq qizdirilgan yog'da har ikki tomonini tillarang bo'lguncha qovuring.",
      "Qog'oz salfetkada ortiqcha yog'ini shimdirib issiq holda torting.",
    ],
    'ijjan-xorazm': [
      "Yangi yog'siz mol lahm go'shtini o'tkir pichoqda mayda qiyma holiga keltiring.",
      "Piyozni juda mayda to'g'rab, tuz, murch va ozgina qaynatib sovutilgan suv bilan aralashtiring.",
      "Pomidorni mayda kubik qilib yoniga qo'shing.",
      "Yangi non va ko'katlar bilan darhol dasturxonga torting (faqat yangi sifatli go'shtdan tayyorlanadi).",
    ],
    'beshbarmoq': [
      "Go'shtni tuzli suvda ko'pikini olib 1,5 soat yumshaguncha qaynating.",
      "Yupqa yoyilgan xamirni yirik to'rtburchak qilib kesing va go'sht sho'rvasida 4–5 daqiqa pishiring.",
      "Piyozni yarim halqa to'g'rab, ustidan issiq sho'rva yog'idan quyib tuzda yumshating.",
      "Katta laganga xamir, bo'laklangan go'sht va piyozni terib, sho'rvasini kosada qo'shib bering.",
    ],
    'tok-dolma': [
      "Yangi yoki tuzlangan tok barglarini qaynoq suvda 2 daqiqa chayib yumshating.",
      "Qiyma, yuvilgan guruch, mayda piyoz va ko'katlarni aralashtiring.",
      "Har tok bargiga qiymadan solib zich konvert qilib o'rang va qozonga tering.",
      "Ustiga likopcha bostirib suv quying va past olovda 40 daqiqa pishiring.",
    ],
    'qovurilgan-amudaryo-baliq': [
      "Baliq filesini yuvib qog'oz sochiq bilan quriting, tuz va limon sharbati surting.",
      "15 daqiqa marinadlab ta'mini singdiring.",
      "Gril tova yoki pechda ozroq yog' bilan har tomonini 5–7 daqiqa qizartirib pishiring.",
      "Limon bo'lagi va yangi ko'katlar bilan issiq torting.",
    ],
    'grechka-tovuq-kokrak': [
      "Grechkani yuvib 1:2 nisbatda qaynoq suvga soling va qopqoq ostida 15 daqiqa bug'lang.",
      "Tovuq ko'kragini bo'laklab ozgina zaytun/o'simlik yog'i va ko'katlar bilan tovada yoki bug'da 12 daqiqa pishiring.",
      "Sabzavotlarni yengil bug'da yumshating.",
      "Tarelkaga grechka, tovuq va sabzavotlarni chiroyli joylashtirib torting.",
    ],
    'guruch-bugda-kotlet': [
      "Yog'siz mol go'shti qiymasiga mayda piyoz va qirg'ichlangan sabzi qo'shib kotletlar yasang.",
      "Bug' qozonda yoki qopqoqli tovada ozgina suvda 20–25 daqiqa bug'lab pishiring.",
      "Alanga guruchni yuvib yumshoq bo'lguncha qaynatib damlang.",
      "Guruch bilan bug'langan kotletlarni issiq holda dasturxonga torting.",
    ],
    'qoy-goshtli-shorva': [
      "Qo'y go'shtini sovuq suvga solib qaynating va ko'pikini oling.",
      "Past olovda 35 daqiqa qaynatgach, yirik archilgan sabzi va piyozni qo'shing.",
      "20 daqiqadan so'ng kartoshka va pomidorni soling.",
      "Kartoshka pishgach ko'kat sepib kosalarda issiq torting.",
    ],
    'tovuq-shorva': [
      "Terisiz tovuq sonini sovuq suvda qaynatib ko'pikini oling.",
      "To'g'ralgan sabzi va piyozni qo'shib 20 daqiqa past olovda pishiring.",
      "Kubik kesilgan kartoshkani solib yana 15 daqiqa qaynating.",
      "Tuzini rostlab, ustiga mayda shivit sepib suzing.",
    ],
    'mastava': [
      "Qozonda mayda to'g'ralgan go'sht, piyoz, sabzi va pomidorni oz yog'da qovuring.",
      "Suv quyib qaynagach kubik kesilgan kartoshka va yuvilgan guruchni soling.",
      "Past olovda guruch va kartoshka yumshaguncha 20 daqiqa qaynating.",
      "Kosalarga suzib, ustiga qatiq va mayda ko'kat qo'shib torting.",
    ],
    'moshxorda': [
      "Moshni yuvib qozondagi qovurilgan go'sht, piyoz va sabzi ustiga soling.",
      "Suv quyib mosh yorilguncha 30 daqiqa qaynating.",
      "Guruchni solib yana 15–18 daqiqa yumshaguncha pishiring.",
      "Oxirida tuz solib, qatiq va shivit bilan dasturxonga bering.",
    ],
    'suyuq-lagmon': [
      "Go'shtni ingichka to'g'rab piyoz, sabzi, bulg'or qalampiri va pomidor bilan qovuring.",
      "Suv quyib 25 daqiqa qayla (vaju) qaynating.",
      "Alohida idishda lag'mon xamirini qaynatib sovuq suvda chaying.",
      "Kosaga lag'mon solib, ustidan issiq qayla quying.",
    ],
    'qovurma-lagmon': [
      "Lag'monni tuzli suvda pishirib suzib qo'ying.",
      "Kuchli olovda tovada go'sht, baqlajon, bulg'or qalampiri va piyozni qovuring.",
      "Qovurma ustiga pishgan lag'monni solib 3–4 daqiqa birga qovuring.",
      "Ko'katlar bilan issiq likopchada torting.",
    ],
    'ugra-osh': [
      "Go'sht va sabzidan tiniq sho'rva qaynatib pishiring.",
      "Yupqa yoyilgan xamirni mayda qilib kesib unini elab oling.",
      "Qaynab turgan sho'rvaga kesilgan ugrani solib 6–7 daqiqa qaynating.",
      "Kosada shivit bilan birga torting.",
    ],
    'chuchvara-shorva': [
      "Piyoz va pomidorni oz yog'da qovurib, suv quyib sho'rva qaynating.",
      "Tayyor chuchvaralarni qaynab turgan sho'rvaga soling.",
      "Chuchvaralar yuzaga chiqqach past olovda 6–8 daqiqa pishiring.",
      "Qatiq va ko'katlar bilan issiq kosada bering.",
    ],
    'koza-shorva': [
      "Noxatni kechqurun sovuq suvda iviting.",
      "Sopol ko'za yoki qozonga qo'y go'shti, noxat, sabzi va piyozni joylashtirib suv quying.",
      "Past olovda 1 soatdan oshiq noxat yumshaguncha qaynating.",
      "Oxirida kartoshka qo'shib yana 20 daqiqa pishiring va torting.",
    ],
    'achichuk': [
      "Pishgan shirali pomidorlarni yupqa yarim doira qilib to'g'rang.",
      "Piyozni juda yupqa halqa qilib kesing va sovuq suvda yengil chaying.",
      "Pomidor, piyoz va mayda ko'katni ehtiyotkorlik bilan aralashtiring.",
      "Dasturxonga tortishdan oldin ozgina tuz seping (suvi chiqmasligi uchun).",
    ],
    'baqlajonli-salat': [
      "Baqlajon va bulg'or qalampirini duxovkada yoki grilda 20 daqiqa pishiring.",
      "Po'stini archib yirik kubiklarga to'g'rang.",
      "Yangi pomidor, mayda shivit va ozgina yog' qo'shib aralashtiring.",
      "Tuzini rostlab iliq yoki sovuq holda torting.",
    ],
    'sabzili-salat-yogsiz': [
      "Qizil sabzini tozalab yirik qirg'ichdan o'tkazing.",
      "Shivit ko'katini mayda to'g'rab qo'shing.",
      "Limon sharbati va bir choy qoshiq o'simlik yog'i quyib aralashtiring.",
      "Taom yonida vitaminli salat sifatida torting.",
    ],
    'bodring-pomidor-suzma': [
      "Bodring va pomidorni o'rtacha kubik shaklida to'g'rang.",
      "Suzmani ozgina tuz va mayda shivit bilan silliq qilib aralashtiring.",
      "Sabzavotlarga suzmali sousni qo'shib ehtiyotkorlik bilan aralashtiring.",
      "Sovuq holda darhol dasturxonga qo'ying.",
    ],
    'karam-bodring-salat': [
      "Yangi karamni juda ingichka somoncha to'g'rab, chimdim tuz bilan qo'lda yumshating.",
      "Bodringni somoncha kesib karamga qo'shing.",
      "Shivit va ozgina yog' bilan yaxshilab aralashtiring.",
      "Yengil gazak yoki asosiy taom yonida torting.",
    ],
    'sutli-guruch-botqa': [
      "Guruchni yaxshilab yuvib ozgina suvda 10 daqiqa yarim pishguncha qaynating.",
      "Issiq sut quyib past olovda doim aralashtirib 15 daqiqa pishiring.",
      "Olovdan olib 5 daqiqa qopqoq ostida damlang.",
      "Iliq holda ustiga bir choy qoshiq asal qo'shib torting.",
    ],
    'suli-yormasi-botqasi': [
      "Sut va suv aralashmasini kichik kastryulkada qaynating.",
      "Suli yormasini solib past olovda aralashtirib 6–8 daqiqa pishiring.",
      "Mayda to'g'ralgan o'rikni qo'shib 2 daqiqa damlang.",
      "Iliq nonushta sifatida kosada dasturxonga torting.",
    ],
    'qaynatma-tuxum-kokat': [
      "Tuxumlarni sovuq suvga solib qaynagach o'rtacha olovda 7–8 daqiqa pishiring.",
      "Darhol sovuq suvga solib sovuting va po'stini tozalang.",
      "Bodringni parrak qilib kesing va shivit bilan likopchaga tering.",
      "Tuxumlarni ikkiga bo'lib chimdim tuz bilan torting.",
    ],
    'sabzavotli-omlet': [
      "Pomidor va bulg'or qalampirini mayda kubik qilib tovada 3 daqiqa yumshating.",
      "Tuxumni sut va chimdim tuz bilan yaxshilab ko'pirtiring.",
      "Sabzavotlar ustiga quyib qopqoq ostida past olovda 6–8 daqiqa pishiring.",
      "Issiq holda ko'kat sepib likopchaga oling.",
    ],
    'tvorog-va-asal': [
      "5% li tvorogni likopcha yoki kosaga solib sanchqida yengil yumshating.",
      "O'rikni yuvib mayda bo'laklarga to'g'rang.",
      "Tvorog ustidan o'rik va tabiiy asalni quying.",
      "Nonushta yoki foydali tamaddi sifatida darhol iste'mol qiling.",
    ],
    'suzma-kokat': [
      "Shivit ko'katini mayda qilib to'g'rang.",
      "Suzma bilan aralashtirib bir hil mayin massa hosil qiling.",
      "Ta'bga ko'ra chimdim tuz qo'shing.",
      "Non yoki sabzavot bo'laklari bilan torting.",
    ],
    'uy-qatigi': [
      "Uy qatig'ini kosaga quyib silliq bo'lguncha aralashtiring.",
      "Sovutilgan yoki xona haroratida dasturxonga torting.",
      "Xohishga ko'ra mayda shivit yoki bodring qo'shish mumkin.",
    ],
    'tandir-somsa': [
      "Tuzli xamirni yoyib yog' surting va rulet qilib o'rab muzlatgichda 30 daqiqa tindiring.",
      "Kesib zuvalachalar yoyib, mayda to'g'ralgan go'sht va piyoz qiymasini soling.",
      "Uchburchak shaklida tugib, yuziga tuxum surtib kunjut seping.",
      "Tandir yoki 200°C duxovkada 30–35 daqiqa tillarang bo'lguncha pishiring.",
    ],
    'kok-somsa': [
      "Ismaloq va ko'katlarni yuvib mayda to'g'rang, piyoz va chimdim tuz bilan aralashtiring.",
      "Yupqa xamir bo'laklari o'rtasiga ko'katli nachinka solib tuging.",
      "Pech listiga terib ustiga yengil suv yoki tuxum surting.",
      "190°C duxovkada 22–25 daqiqa pishiring.",
    ],
    'obi-non': [
      "Un, iliq suv, xamirturush va tuzdan silliq xamir qorib 1 soat oshiring.",
      "Zuvalalarga bo'lib o'rtasini yupqalab chakich (naqsh) bosing.",
      "Yuziga ozgina sut yoki suv surtib kunjut seping.",
      "Qizdirilgan tandir yoki 230°C pechda 15–18 daqiqa qizartirib yoping.",
    ],
    'xorazm-patir-non': [
      "Un, iliq sut, ozgina yog', xamirturush va tuzdan yumshoq xamir qorib 1 soat oshiring.",
      "Katta doira shaklida yoyib chetlarini qalin qoldiring va o'rtasiga chakich uring.",
      "15 daqiqa dam bergach ustiga qatiq yoki sut surting.",
      "210°C pechda yoki tandirda 20 daqiqa pishiring.",
    ],
    'ayron-sovuq': [
      "Qatiqqa sovuq toza suv va chimdim tuz qo'shing.",
      "Ko'pik hosil bo'lguncha yaxshilab chayqang yoki ko'pirtiring.",
      "Mayda to'g'ralgan shivit yoki yalpiz solib aralashtiring.",
      "Stakanlarga quyib salqin holda torting.",
    ],
    'yong-oq-orik-gazak': [
      "Quritilgan o'riklarni iliq suvda yuvib quriting.",
      "Yong'oq mag'zini saralab tozalang.",
      "Ikki masalliqni porsiyaga moslab idishga soling va energiya beruvchi tamaddi sifatida tanovul qiling.",
    ],
    'sabzavotli-parhez-shorva': [
      "Kartoshka, qovoq, sariq sabzi va karamni kubik shaklida to'g'rang.",
      "Qaynab turgan toza suvga avval sabzi va kartoshkani solib 10 daqiqa pishiring.",
      "So'ng qovoq va karamni qo'shib yana 12 daqiqa past olovda qaynating.",
      "Tuzini me'yorida solib, iliq holda dasturxonga torting.",
    ],
    'tovuq-va-qovoq-pyure': [
      "Tovuq ko'kragi, qovoq va kartoshkani bo'laklab bug'da yoki oz suvda 20 daqiqa yumshating.",
      "Pishgan masalliqlarni ozgina bulyon bilan blenderda mayin pyure holiga keltiring.",
      "Tuzini rostlab 1 daqiqa isiting.",
      "Iliq holda oson hazm bo'ladigan parhez taom sifatida torting.",
    ],
    'tvorog-va-pishirilgan-olma': [
      "Olmani yuvib o'zagini o'yib oling va 180°C duxovkada 15 daqiqa yumshaguncha pishiring.",
      "Iliq olmani tarelkaga olib, yoniga yoki ichiga 5% li tvorogni joylashtiring.",
      "Ta'bga ko'ra chimdim dolchin sepib desert sifatida torting.",
    ],
    'goshtli-qaynatma-bulon': [
      "Qo'y go'shtini sovuq suvga solib sekin olovda qaynating va ko'pikini tozalang.",
      "Tozalangan sabzavotlar (piyoz, kartoshka) qo'shib 1 soat past olovda qaynating.",
      "Tuzini oxirida solib bulyonni suzing.",
      "Issiq holda alohida yoki go'shti bilan kosada bering.",
    ],
  };

  static const Map<String, List<String>> _keywordSlugs = {
    'tovuq palov': ['tovuq-palov-yengil'],
    'zigir osh': ['samarqand-zigir-osh'],
    'palov': ['choyxona-palov'],
    'osh': ['choyxona-palov'],
    'qovoqli manti': ['qovoqli-manti'],
    'manti': ['goshtli-manti'],
    'dimlama': ['dimlama'],
    'qozon kabob': ['qozon-kabob'],
    'tovuq shashlik': ['tovuq-shashlik'],
    'gril tovuq': ['tovuq-shashlik'],
    'qiyma shashlik': ['qiyma-shashlik'],
    'shashlik': ['mol-goshtli-shashlik'],
    'norin': ['norin'],
    'xonim': ['xonim'],
    'tuxum barak': ['tuxum-barak-xorazm'],
    'chuchvara shorva': ['chuchvara-shorva'],
    'chuchvara': ['qaynatma-chuchvara'],
    'shivit oshi': ['shivit-oshi-xorazm'],
    'gumma': ['gumma-xorazm'],
    'ijjan': ['ijjan-xorazm'],
    'beshbarmoq': ['beshbarmoq'],
    'dolma': ['tok-dolma'],
    'baliq': ['qovurilgan-amudaryo-baliq'],
    'grechka': ['grechka-tovuq-kokrak'],
    'kotlet': ['guruch-bugda-kotlet'],
    'tovuq shorva': ['tovuq-shorva'],
    'mastava': ['mastava'],
    'moshxorda': ['moshxorda'],
    'qovurma lagmon': ['qovurma-lagmon'],
    'lagmon': ['suyuq-lagmon'],
    'ugra': ['ugra-osh'],
    'koza shorva': ['koza-shorva'],
    'achichuk': ['achichuk'],
    'baqlajon': ['baqlajonli-salat'],
    'sabzili salat': ['sabzili-salat-yogsiz'],
    'bodring, pomidor': ['bodring-pomidor-suzma'],
    'karam': ['karam-bodring-salat'],
    'shirguruch': ['sutli-guruch-botqa'],
    'sutli guruch': ['sutli-guruch-botqa'],
    'suli': ['suli-yormasi-botqasi'],
    'qaynatma tuxum': ['qaynatma-tuxum-kokat'],
    'omlet': ['sabzavotli-omlet'],
    'pishirilgan olma': ['tvorog-va-pishirilgan-olma'],
    'tvorog': ['tvorog-va-asal'],
    'suzma': ['suzma-kokat'],
    'qatiq': ['uy-qatigi'],
    'kok somsa': ['kok-somsa'],
    'somsa': ['tandir-somsa'],
    'patir': ['xorazm-patir-non'],
    'obi non': ['obi-non'],
    'ayron': ['ayron-sovuq'],
    'orik': ['yong-oq-orik-gazak'],
    'parhez shorva': ['sabzavotli-parhez-shorva'],
    'pyure': ['tovuq-va-qovoq-pyure'],
    'bulyon': ['goshtli-qaynatma-bulon'],
    'shorva': ['qoy-goshtli-shorva'],
  };

  static String _norm(String raw) {
    return raw
        .toLowerCase()
        .replaceAll("o'", 'o')
        .replaceAll('o‘', 'o')
        .replaceAll('o’', 'o')
        .replaceAll("g'", 'g')
        .replaceAll('g‘', 'g')
        .replaceAll('g’', 'g')
        .replaceAll("'", '')
        .replaceAll('‘', '')
        .replaceAll('’', '')
        .replaceAll('`', '')
        .trim();
  }

  /// Returns rich step-by-step cooking instructions for a dish when available,
  /// upgrading generic 2-step placeholders into practical kitchen steps.
  static List<String> resolve({
    String? slug,
    required String name,
    List<String> existingSteps = const [],
    String? category,
    String? cookingMethod,
  }) {
    final cleaned = existingSteps
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();
    final isGenericPlaceholder = cleaned.isEmpty ||
        (cleaned.length <= 2 &&
            cleaned.any((s) => s.toLowerCase().contains('masalliqlarni tayyorlang')));

    if (!isGenericPlaceholder && cleaned.length >= 3) {
      return cleaned;
    }

    if (slug != null && _stepsBySlug.containsKey(slug.trim())) {
      return _stepsBySlug[slug.trim()]!;
    }

    final norm = _norm(name);
    for (final entry in _keywordSlugs.entries) {
      if (norm.contains(entry.key)) {
        final targetSlug = entry.value.first;
        if (_stepsBySlug.containsKey(targetSlug)) {
          return _stepsBySlug[targetSlug]!;
        }
      }
    }

    if (cleaned.isNotEmpty && !isGenericPlaceholder) return cleaned;

    final method = _norm(cookingMethod ?? '');
    if (method.contains('bug')) {
      return const [
        "Masalliqlarni tozalab bir xil o'lchamda to'g'rang.",
        "Bug' qozonga joylashtirib, ustiga ozgina tuz va ko'kat seping.",
        "Qopqoqni yopib 20–25 daqiqa yumshaguncha bug'da pishiring.",
      ];
    }
    if ((category ?? '').contains('salat')) {
      return const [
        "Barcha sabzavot va ko'katlarni yaxshilab yuvib quriting.",
        "Bir xil bo'laklarga to'g'rab chuqur idishga soling.",
        "Ozgina o'simlik yog'i yoki limon sharbati bilan aralashtirib torting.",
      ];
    }
    return const [
      "Asosiy masalliqlarni tozalab, porsiyaga mos o'lchamda to'g'rang.",
      "Parhez usuliga mos ravishda qaynatib, bug'da yoki oz yog'da yumshaguncha pishiring.",
      "Tuzini me'yorida rostlab, ko'katlar bilan iliq holda dasturxonga torting.",
    ];
  }
}
