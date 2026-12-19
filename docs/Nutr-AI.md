# Texnik topshiriq: Nutri AI — Asosiy talab qilinadigan funksiyalar

O'zbekistonning Urganch shahridan boshlab ishga tushiriladigan va boshqa shaharlarga kengaytirishga mo'ljallangan, shaxsiy ovqatlanish, o'zbek taomlari bazasi hamda porsiyasi standartlashtirilgan sog'lom taomlarni yetkazib berishni birlashtiruvchi **Nutri AI** (*"Sog'lom hayot — aqlli tanlov bilan!"*) platformasini yarating.

Repozitoriyda mavjud texnologik stek va qoidalarga amal qiling. Agar loyiha bo'sh repozitoriydan boshlanayotgan bo'lsa, kuchli tiplash (strong typing) va relyatsion ma'lumotlar bazasiga ega minimal, yaxlit full-stack arxitekturani tanlang hamda kod yozishdan oldin tanlovingizni qisqacha izohlang.

---

## Umumiy qoidalar va cheklovlar

- **Til va lokalizatsiya:** Interfeysning asosiy tili — **o'zbek tili (lotin yozuvi)**. Keyinchalik ingliz tilini qo'shish imkoniyati bo'lishi uchun barcha UI matnlarini i18n qatlami orqali boshqaring. **Rus tilidan foydalanmang.**
- **O'lchov birliklari va valyuta:** Faqat metrik tizim (`g`, `kg`, `cm`/`sm`, `ml`, `kcal`/`kkal`). Valyuta — **UZS (`so'm`)**, ma'lumotlar bazasida qat'iy ravishda **butun son (integer)** sifatida saqlanadi (hech qachon kasr/float emas) va chiroyli formatlanadi (masalan, `39 000 so'm`).
- **Hududiy qamrov:** Dastlabki yetkazib berish zonalari **Urganch** uchun sozlanadi; shahar va zonalar kodga qattiq yozilmasdan (hardcode), alohida sozlanadigan obyektlar (entities) sifatida saqlanadi.
- **Brend ranglar palitrasi:** Nutri AI palitrasiga asoslangan minimal va aniq interfeys — asosiy rang to'q o'rmon yashili (forest green), aksent rang yorqin barg yashili (bright leaf green), toza neytral fon yuzalari (ortiqcha gradientlar va bezak shovqinidan qoching).
- **Tashqi xizmatlar uchun adapter shabloni (Adapter Pattern):** AI ratsion tuzish (LLM), taom suratini AI tahlil qilish (VLM), SMS/OTP autentifikatsiya va to'lov shlyuzlari env orqali sozlanadigan toza provayder interfeyslari ortida bo'lishi kerak **va** API kalitlari mavjud bo'lmaganda ishlaydigan mahalliy mock/deterministik drayverlarga ega bo'lsin. Hech qachon chala stublar qoldirmang yoki muvaffaqiyatni jimjit soxtalashtirmang.
- **Server tomonidagi nazorat:** Rollarga asoslangan ruxsat nazorati (RBAC) va obuna imkoniyatlarini (entitlements) faqat UI'da yashirish bilan cheklanmasdan, backend/API darajasida qat'iy tekshiring.

---

## Foydalanuvchi rollari

1. **B2C foydalanuvchi** — vaznini nazorat qilmoqchi bo'lgan kattalar, talabalar, band mutaxassislar va oilalar.
2. **Hamkor oshxona (`Oshxona / Restoran`)** — porsiyasi standartlashtirilgan taomlarni tayyorlab yetkazuvchi B2B sotuvchi.
3. **Dietolog (`Dietolog`)** — 1-ga-1 konsultatsiya va shaxsiy ratsionlar taqdim etuvchi ovqatlanish mutaxassisi.
4. **B2B tashkilot (`Korporativ / Fitnes klub`)** — xodimlar ro'yxati va ommaviy buyurtmalarni boshqaruvchi korporativ tushlik tashkilotchilari hamda fitnes klublar.
5. **Admin** — asosiy o'zbek taomlari bazasini, oshxonalarni tasdiqlashni, komissiya stavkalarini, taklif kodlarini va tahliliy ma'lumotlarni boshqaradi.

---

## Asosiy funksional modullar (Must-Have)

### 1. Autentifikatsiya, onboarding va biometrik profil
- Ro'yxatdan o'tish/kirish (email yoki OTP-ga tayyor provayder abstraksiyasi bilan telefon raqami orqali), sessiyalarni boshqarish, chiqish va RBAC bo'yicha yo'naltirish (routing).
- Bosqichma-bosqich onboarding quyidagilarni to'playdi: yosh, jins, bo'y (`cm`), joriy vazn (`kg`), maqsad vazn (`kg`), faollik darajasi, maqsad (`lose`, `maintain`, `gain`), kunlik ovqatlanishlar soni, parhez cheklovlari/allergiyalar, yoqtirmaydigan mahsulotlar, uyda pishirish va buyurtma berish odati, budjet darajasi hamda ixtiyoriy oila/xonadon a'zolari soni.
- Mifflin-St Jeor formulasi asosida BMR, TDEE, kunlik kaloriya me'yori (`kcal`), makronutriyentlar taqsimoti (`protein`, `fat`, `carbs`, `g` da) va kunlik suv me'yori (`ml`) avtomatik hisoblanadi; qo'lda tahrirlash/o'zgartirish imkoniyati saqlanadi.
- **Natijalarni kuzatish:** Kunlik/davriy vazn kiritish, maqsadga erishish grafigi va rejaga amal qilish seriyalari (streaks).
- **Pilot rejimini qo'llab-quvvatlash:** Yopiq beta-testlar (masalan, Urganchdagi dastlabki 300–400 foydalanuvchi) uchun admin yoqib-o'chira oladigan taklif kodi (invite-code) / kutish ro'yxati (waitlist) to'sig'i.

### 2. O'zbek taomlari va mahalliy mahsulotlar bazasi (Eng yuqori ustuvorlik)
- G'arb taomlari bazasi emas, balki aynan **o'zbek taomlari va mahalliy mavjud mahsulotlarga** asoslangan markaziy (kanonik) ma'lumotlar bazasi (masalan: *osh/palov*, *mastava*, *lag'mon*, *manti*, *sho'rva*, *somsa*, *shashlik*, *norin*, *achichuk*, *qatiq*, *suzma*, *non* va boshqalar).
- **Variantlar va tayyorlanish kontekstini qo'llab-quvvatlash:** restoran va uy sharoitida pishirilgan variantlar, yog' miqdori, go'sht turi, yog'siz/yog'li turlar hamda **har 100 g uchun** va **mahalliy porsiya birliklari** (*porsiya*, *kosa*, *dona*, *bo'lak*, `ml`) bo'yicha grammlarga aniq bog'langan hisob.
- Har bir yozuv maydonlari: o'zbekcha nomi, muqobil yozilishlari/sinonimlar, kategoriya, tayyorlash vaqti, `kcal`, `protein_g`, `fat_g`, `carbs_g`, `fiber_g`, gramm og'irliklari bilan masalliqlar ro'yxati, tayyorlash bosqichlari (retsept), allergenlar, mahalliy mavjudlik/mavsumiylik teglari, taxminiy narxi (`so'm`), surat va `verified_by_dietitian` belgisi.
- **O'zbek lotin yozuvini normallashtiruvchi qidiruv:** Apostrof variantlari (`'`, `‘`, `’`, `` ` ``, apostrofsiz ASCII ko'rinish) va keng tarqalgan sinonimlarni (masalan, `osh` ↔ `palov`, `shorva` ↔ `sho'rva`) birdek tanib qidirish.
- **Foydalanuvchining shaxsiy retseptlari:** Foydalanuvchilar masalliqlardan shaxsiy taomlarini yaratishi mumkin; har 100 g va bir porsiya uchun ozuqaviy qiymat jonli ravishda avtomatik hisoblanadi.
- **Admin moderatsiyasi va ommaviy import/eksport:** Yozuvlarni qo'shish/tahrirlash/tasdiqlash hamda CSV yoki JSON orqali import/eksport qilish.

### 3. AI shaxsiy ratsion generatori (`Shaxsiy AI reja` va `Mahalliy ratsion`)
- Foydalanuvchining `kcal`/makro maqsadlari, o'zbek taomlari bo'yicha tanlovlari, allergiyalar, yoqtirmaydigan mahsulotlar, ovqatlanishlar soni, budjet va mahalliy mahsulotlar mavjudligiga moslashtirilgan **1 kunlik va 7 kunlik shaxsiy rejalar** tuzish — doimiy qo'lda kiritish zaruratini yo'qotish.
- **Porsiyani avtomatik masshtablash:** Har bir kun sozlanadigan ruxsat etilgan og'ish (standart `±5%`) ichida kaloriya va makro maqsadlariga tushishi uchun taom/masalliqlarning aniq gramm og'irligini moslashtirish.
- **Tuzilgan natija (structured output) tekshiruvi:** LLM javoblarini qat'iy JSON sxemasi bo'yicha tekshirish va taomlarni ma'lumotlar bazasidagi haqiqiy ID'larga bog'lash (hech qachon bazadan uzilgan yoki tasdiqlanmagan makro ko'rsatkichlarni o'ylab topmang).
- **Har bir taom bo'yicha boshqaruv:**
  - Kunlik makro muvozanatini buzmagan holda bitta taomni yoki butun kunni bir bosishda **almashtirish / qayta tuzish (Swap / Regenerate)**.
  - Har bir taomni **"Uyda pishirish"** (retsept va masalliqlar grammida ko'rinadi) va **"Hamkor oshxonadan buyurtma qilish"** (standartlashtirilgan porsiyali mos menyu taomlariga ulanadi) o'rtasida belgilash/almashtirish.
- **Avtomatik xarid ro'yxati:** Tanlangan kunlardagi "uyda pishirish" taomlarining masalliqlarini yagona, takrorlanmas ro'yxatga (`g`, `kg`, `ml`, `dona`) jamlash va belgilab chiqish (check-off) holatini saqlash.
- **Oila rejimi (Family Mode):** Har bir oila a'zosi uchun porsiya koeffitsiyentlaridan foydalanib, retseptlar va xarid ro'yxatini xonadon hajmiga moslab masshtablash.

### 4. Qulay kaloriya va makro kuzatuvi (`Kaloriya / makro hisobi`)
- Kunlik boshqaruv paneli (dashboard): iste'mol qilingan va qolgan `kcal`, `protein/fat/carbs` (`g` da) progress-barlari, ovqatlanish vaqtlari (*Nonushta*, *Tushlik*, *Kechki ovqat*, *Tamaddi*) va suv ichish hisoblagichi (`ml`).
- **Bir bosishda "Rejadagidek yedim" deb belgilash:** Qo'lda kiritmasdan, rejalashtirilgan taomlarni to'g'ridan-to'g'ri ratsiondan belgilab qayd etish.
- **Buyurtmalardan avtomatik qayd etish:** Hamkor oshxonadan qilingan buyurtma `Delivered` holatiga o'tganda, uning aniq standartlashtirilgan vazni va makrolari bilan kundalikka avtomatik kiritish (qisman yeyilgan bo'lsa, oson tahrirlash/bekor qilish imkoniyati bilan).
- **Qo'lda tezkor kiritish:** O'zbek taomlari bazasidan qidirish + gramm slayderi + tayyor porsiya tugmalari (`0.5x`, `1x`, `1.5x`), sevimlilar/oxirgilar va tezkor ixtiyoriy `kcal`/makro kiritish.
- **Tarix va dinamika:** Kalendar ko'rinishi hamda haftalik/oylik `kcal`, makro va vazn bo'yicha rejaga amal qilish grafiklari.

### 5. Taom suratini AI tahlil qilish (`AI foto tahlili`)
- Taom suratini yuklash yoki kamera orqali olish (fayl hajmi/MIME turi tekshiriladi va xavfsiz saqlanadi).
- Vision adapteri taom nomzodlarini aniqlaydi (birinchi navbatda **o'zbek taomlari bazasi** bo'yicha moslik qidiradi, topilmasa umumiy makro baholashga o'tadi), umumiy porsiya vaznini (`g`), `kcal`/`O/Y/U` (`P/F/C`) tarkibini va ishonchlilik darajasini (confidence score) qaytaradi.
- **Saqlashdan oldin majburiy ko'rib chiqish va tuzatish bosqichi:** Foydalanuvchi topilgan taomni tasdiqlashi/o'zgartirishi, gramm slayderi yoki tayyor tugmalar bilan vaznni moslashtirishi, keng tarqalgan qo'shimchalarni (masalan, ortiqcha *yog'*, *non*, salat) yoqib-o'chirishi va Saqlash tugmasini bosishi shart.
- Adminlar aniqlik va tuzatish foizini (correction rate) o'lchashi uchun AI'ning dastlabki taxmini hamda foydalanuvchi tuzatgan yakuniy taom/vazn ma'lumotlar bazasida saqlanadi.
- Foto tahlilni majburiy kundalik jarayon emas, balki ixtiyoriy tezkor vosita (va Premium obuna bilan cheklangan funksiya) sifatida amalga oshiring.

### 6. Hamkor oshxonalar marketpleysi va standartlashtirilgan porsiya buyurtmasi (`Parhez taomini yetkazish`)
- Foydalanuvchi tanlagan yetkazib berish zonasidagi (dastlabki zonalar Urganch uchun yaratiladi) tasdiqlangan hamkor oshxonalarni ko'rish.
- Filtrlar: kaloriya oralig'i, minimal oqsil miqdori, parhez maqsadi/tegi, allergenlarni chiqarib tashlash, narx (`so'm`), yetkazib berish vaqti, reyting va **"Bugungi qolgan makrolarimga mos"** filtri.
- **Qat'iy porsiya standarti (`porsiya standarti`):** Buyurtma qilinadigan har bir menyu taomida aniq porsiya vazni (`g`), `kcal`, `protein_g`, `fat_g`, `carbs_g`, masalliqlar ro'yxati, allergenlar, narx (`so'm`) va kunlik qoldiq soni **majburiy** ko'rsatilishi shart. Majburiy ozuqaviy qiymat/vazn maydonlari to'ldirilmagan menyu taomini chop etishni bloklang.
- **Ratsiondan buyurtmaga ko'prik:** Bitta rejalashtirilgan taomni buyurtma qilish, rejadagi taomni `±10% kcal` doirasidagi oshxona taomiga almashtirish yoki ko'p kunlik/haftalik taom qutilari (meal-box bundles) jadvalini tuzish.
- **Savat va rasmiylashtirish (Checkout):** Manzil va Urganch yetkazib berish zonasini tanlash, yetkazib berish vaqt oralig'i (`ASAP` yoki belgilangan tushlik/kechki ovqat oynalari), izohlar, mahsulotlar summasi + yetkazib berish narxi + jami summa (butun `so'm` da).
- **To'lov abstraksiyasi:** O'zbekiston mahalliy to'lov tizimlari hamda olishda to'lash (Cash on Delivery) usullarini qo'llab-quvvatlovchi interfeys; dev/test rejimida standart mock to'lov oqimi muammosiz yakunlanadi.
- **Buyurtma hayot sikli:** `pending` → `confirmed` → `preparing` → `ready` → `out_for_delivery` → `delivered` (yoki `cancelled`/`rejected`), vaqt belgilari va holat bildirishnomalari bilan.
- **Yetkazib berilgandan keyingi fikr-mulohaza:** Yulduzcha bahosi + alohida **porsiya aniqligi** tasdig'i (yetkazilgan vazn/sifat yorliqdagiga mos keldimi?).

### 7. Monetizatsiya, obuna huquqlari va dietolog konsultatsiyalari
- **Tariflar (Bepul va Premium):**
  - *Bepul (Free):* Biometrik kalkulyator, o'zbek taomlari bazasidan qidirish, qo'lda qayd etish, oddiy kunlik ko'rinish, hamkor oshxonalardan buyurtma berish.
  - *Premium (sozlanadigan standart narx: **`39 000 so'm/oy`**):* To'liq 7 kunlik AI ratsionlar va cheksiz almashtirish, AI foto tahlili kvotasi, aqlli xarid ro'yxati, oila uchun masshtablash, kengaytirilgan tahliliy grafiklar.
- Oylik to'lov yozuvlari, promo/sinov muddatlari, obunani bekor qilish, admin orqali narxni tahrirlash va backend darajasidagi qat'iy ruxsat nazoratini qo'llab-quvvatlovchi tizim.
- **Komissiya hisobi:** Sozlanadigan platforma komissiya stavkasi (standart oraliq **12–15%**, har bir hamkor oshxona uchun alohida o'zgartirish mumkin). Har bir buyurtmada o'zgarmas (immutable) nusxalarni saqlang: `subtotal_uzs`, `delivery_fee_uzs`, `commission_rate_bps`, `commission_uzs`, `kitchen_payout_uzs`.
- **1-ga-1 dietolog konsultatsiyasi va shaxsiy reja (`Individual reja / konsultatsiya`):** Tasdiqlangan dietologlarni ko'rish, pullik konsultatsiya vaqtini band qilish, biometrik/kundalik ma'lumotlar nusxasini ulashish (foydalanuvchining aniq rozilik belgisi bilan) va to'g'ridan-to'g'ri rejalashtiruvchiga yuboriladigan dietolog tuzgan shaxsiy ratsionni olish.

### 8. Hamkor oshxona portali (B2B restoran / `Oshxona`)
- Oshxona profilini boshqarish: nomi, tavsifi, Urganchdagi manzil va xizmat ko'rsatiladigan yetkazib berish zonalari, ish vaqti, tayyorlash muddati, tasdiqlanish holati.
- **Standartlashtirilgan menyu CRUD:** Majburiy `weight_g`, `kcal`, `protein_g`, `fat_g`, `carbs_g`, masalliqlar, allergenlar, surat, `price_uzs` va `daily_stock_qty` maydonlari bilan menyu taomlarini yaratish/tahrirlash/arxivlash. Asosiy o'zbek taomlari bazasidan ozuqaviy ko'rsatkich shablonini nusxalash (klonlash) imkoniyati.
- **Buyurtmalar navbati:** Kiruvchi buyurtmalarni qabul qilish/rad etish, holatni bosqichma-bosqich yangilash va taom nomi, aniq gramm vazni, `kcal`, `O/Y/U` (`P/F/C`), mijoz allergenlari hamda yetkazib berish vaqt oralig'i aks etgan **chop etiladigan/ko'riladigan qadoqlash yorlig'ini (packing label)** yaratish.
- **Daromad va to'lovlar reyestri:** Yakunlangan buyurtmalar, yalpi tushum, platforma komissiyasi (`12–15%`), sof to'lov (net payout) va sana oralig'i bo'yicha jamlanmalar.

### 9. B2B korporativ, fitnes klub va dietolog portallari
- **Korporativ tushlik / tashkilot portali:**
  - Xodimlar ro'yxati va har bir kishi uchun tushlik budjeti/maqsad chegaralarini boshqarish.
  - Hamkor oshxonalardan ommaviy va takroriy jadval asosidagi taom buyurtmalarini joylashtirish.
  - Yagona oylik buyurtmalar tarixi va yuklab olinadigan CSV hisob-faktura jamlanmasi.
- **Fitnes klub va dietolog mijozlar portali:**
  - B2C mijozlarni taklif qilish/ulash (mijozning aniq roziligi talab etiladi; istalgan paytda bekor qilinishi mumkin).
  - Ulangan mijozlarning makro me'yorlarga amal qilishi, ovqatlanish kundaligi va vazn dinamikasini ko'rish.
  - Shaxsiy makro maqsadlar yoki maxsus ratsionlarni to'g'ridan-to'g'ri mijozning faol jadvaliga yuborish.
  - Faol B2B paket o'rinlari (seats) va holatini boshqarish.

### 10. Admin panel va retention tahlili
- **Asosiy taomlar bazasi konsoli:** O'zbek taomlarini yaratish/tahrirlash/tasdiqlash, ommaviy CSV/JSON import/eksport, foydalanuvchilar/oshxonalar yuborgan yozuvlarni ko'rib chiqish.
- **Hamkorlar va marketpleys operatsiyalari:** Oshxonalarni tasdiqlash/to'xtatib turish, shubhali makro yorliqlarni audit qilish/belgilash, har bir hamkor uchun komissiya stavkasini o'zgartirish (`12–15%` standartlar), Urganch yetkazib berish zonalarini boshqarish.
- **Tijoriy va kirish nazorati operatsiyalari:** Premium narxini tahrirlash (`39 000 so'm/oy` standart), obunalar/konsultatsiyalar/B2B paketlarni boshqarish, yopiq beta taklif kodlarini yaratish va kuzatish.
- **Tahliliy dashboard:** Ro'yxatdan o'tgan foydalanuvchilar, **MAU**, faol Premium obunachilar, MRR taqsimoti (obunalar, buyurtma komissiyasi, B2B paketlar, konsultatsiyalar), yakunlangan buyurtmalar, GMV, o'rtacha buyurtma qiymati, **retention kogortalari (D7, D30, 1–3-oy)**, ratsionga amal qilish ko'rsatkichi, AI foto tahlilini tuzatish foizi va hamkorlar bo'yicha porsiya aniqligi baholari.

---

## Asosiy ma'lumotlar modeli obyektlari (Minimal talab)

- `users`, `user_profiles`, `weight_logs`, `water_logs`, `invite_codes`
- `dishes`, `dish_variants`, `ingredients`, `dish_ingredients`, `custom_recipes`
- `meal_plans`, `meal_plan_days`, `meal_plan_items`, `grocery_list_items`
- `food_logs`, `ai_photo_analyses` (AI taxmini JSON'i + foydalanuvchi tahrirlagan yakuniy maydonlar saqlanadi)
- `delivery_zones`, `partner_kitchens`, `kitchen_menu_items`, `orders`, `order_items`, `order_reviews`, `payment_transactions`
- `subscriptions`, `dietitian_profiles`, `client_consents`, `consultations`
- `b2b_organizations`, `b2b_members`, `bulk_order_schedules`
- `platform_settings` (sozlanadigan standart narx `39 000`, komissiya bps `1200–1500`, funksiya bayroqlari, pilot taklif kodi to'sig'i)

**Ma'lumotlar invariantlari:**
- Barcha pul miqdorlari butun son `uzs` sifatida saqlanadi.
- Barcha vazn/hajmlar sonli metrik birliklarda (`g`, `ml`, `cm`, `kg`) saqlanadi.
- Kelajakdagi menyu yoki stavka o'zgarishlari eski buyurtmalar va moliyaviy reyestrlarni buzmasligi uchun buyurtma qatorlarida narx, vazn, makrolar va komissiya rasmiylashtirish vaqtida nusxalab (snapshot) saqlanadi.
- Taom yoki menyu elementini o'chirish/arxivlash tarixiy kundaliklar yoki buyurtmalarni buzmasligi kerak.

---

## Talab qilinadigan boshlang'ich ma'lumotlar (Seed Data — darhol ishga tushirishga tayyor)

Haqiqiy va darhol sinab ko'rish mumkin bo'lgan ma'lumotlarni kiriting:
- **40–60 ta haqiqiy o'zbek taomi** (aniq har 100 g va porsiya makrolari, masalliqlar, allergenlar, o'zbek lotincha nomlari, sinonimlar hamda uy va restoran variantlari bilan).
- **Urganchdagi 5 ta namunaviy hamkor oshxona** (Urganch yetkazib berish zonalari bo'yicha), har birida 6–10 ta standartlashtirilgan porsiyali menyu taomi va kunlik qoldiq soni bilan.
- **2 ta tasdiqlangan dietolog**, xodimlar ro'yxatiga ega **1 ta namunaviy korporativ/fitnes tashkilot**, **1 ta admin akkaunti** hamda birinchi ishga tushishda dashboard va tahlillar mazmunli ko'rinishi uchun vazn qaydlari, ratsionlar, ovqatlanish kundaliklari va turli holatlardagi buyurtmalarga ega namunaviy B2C akkauntlar (Bepul + Premium).

---

## Tayyorlik mezonlari (Done Criteria)

1. Tashqi API kalitlarisiz butun zanjir (end-to-end) to'liq ishlaydi (mock AI rejalashtiruvchi, mock VLM foto tahlilchi, mock to'lov drayveri, mock OTP).
2. B2C foydalanuvchi ro'yxatdan o'tishi → `kcal`/makro maqsadlarini olishi → 7 kunlik o'zbekcha ratsion tuzishi → bitta taomni almashtirishi → xarid ro'yxatini ko'rishi → qo'lda tuzatish bilan foto tahlil o'tkazishi → Urganch oshxonasidan standartlashtirilgan porsiyali taom buyurtma qilishi → holatni `delivered` gacha kuzatishi → kunlik kundalikka avtomatik kiritilganini ko'rishi mumkin.
3. Hamkor oshxona standartlashtirilgan menyu taomini yaratishi (vazn/makro yetishmasa bloklanadi), buyurtmani qabul qilib bajarishi, makro qadoqlash yorlig'ini ko'rishi hamda aniq komissiya/sof to'lov (`12–15%`) hisob-kitobini tekshirishi mumkin.
4. Dietolog rozilik bergan mijozni ko'rishi va unga shaxsiy reja yuborishi; B2B tashkilot esa ommaviy jadval asosidagi buyurtmani joylashtirishi mumkin.
5. Backend rollararo ruxsatsiz kirishni bloklaydi va Premium bo'lmagan foydalanuvchilarni faqat Premium endpointlardan to'sadi.
6. Admin MAU, MRR taqsimoti, retention kogortalarini ko'rishi, Premium narxi / komissiya stavkasini tahrirlashi va Urganch taklif kodi to'sig'ini yoqib-o'chirishi mumkin.
7. Quyidagilarni qamrab oluvchi avtomatlashtirilgan testlar qo'shing: BMR/TDEE va makro hisobi, o'zbekcha apostrof qidiruv normallashtiruvi, ratsion masshtablash og'ish chegarasi, buyurtma komissiyasi butun son arifmetikasi, RBAC/obuna cheklovlari hamda buyurtmadan kundalikka avtomatik yozish.
