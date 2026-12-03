#!/usr/bin/env python3
"""Génère translations/<langue>.po pour The Infinite Arcana.

Le catalogue porte six libellés d'interface (la source est le français : la
chaîne passée à tr() est le msgid) plus une entrée plurielle dans les langues
dont le test vérifie les catégories CLDR (en, fr, ru, ar, pl).

Usage : python3 tools/generate_translations.py
Les fichiers produits sont versionnés : ce script ne sert qu'à les régénérer
après modification du tableau ci-dessous.
"""

from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "translations"

# Ordre du catalogue ; la fiche de mission l'annonce à 72 codes mais énumère
# 73 entrées (10 + 10 + 10 + 3 + 10 + 10 + 10 + 10), reprises telles quelles.
KEYS = [
    "Nouvelle donne",
    "Rejouer cette graine",
    "Trier la main",
    "Journal des plis",
    "Aide règles",
    "Fermer",
]

CATALOG = {
    "en": ["New deal", "Replay this seed", "Sort the hand", "Trick log", "Rules help", "Close"],
    "fr": ["Nouvelle donne", "Rejouer cette graine", "Trier la main", "Journal des plis", "Aide règles", "Fermer"],
    "es": ["Nueva mano", "Repetir esta semilla", "Ordenar la mano", "Registro de bazas", "Ayuda de reglas", "Cerrar"],
    "de": ["Neue Runde", "Diesen Startwert wiederholen", "Hand sortieren", "Stichprotokoll", "Regelhilfe", "Schließen"],
    "it": ["Nuova mano", "Ripeti questo seme", "Ordina la mano", "Registro delle prese", "Aiuto regole", "Chiudi"],
    "pt": ["Nova mão", "Repetir esta semente", "Ordenar a mão", "Registo de vazas", "Ajuda das regras", "Fechar"],
    "ru": ["Новая раздача", "Повторить это зерно", "Упорядочить руку", "Журнал взяток", "Помощь по правилам", "Закрыть"],
    "zh": ["新的一局", "重玩此种子", "整理手牌", "墩记录", "规则帮助", "关闭"],
    "ja": ["新しい配り", "このシードで再生", "手札を並べ替え", "トリック履歴", "ルールヘルプ", "閉じる"],
    "ko": ["새 게임", "이 시드로 다시 하기", "손패 정렬", "트릭 기록", "규칙 도움말", "닫기"],
    "ar": ["توزيع جديد", "أعد هذه البذرة", "رتب اليد", "سجل الأشواط", "مساعدة القواعد", "إغلاق"],
    "hi": ["नया वितरण", "यह बीज दोहराएँ", "हाथ क्रमबद्ध करें", "चालों का लॉग", "नियम सहायता", "बंद करें"],
    "bn": ["নতুন বিতরণ", "এই বীজ আবার খেলুন", "হাত সাজান", "চালের লগ", "নিয়ম সহায়তা", "বন্ধ করুন"],
    "pa": ["ਨਵੀਂ ਵੰਡ", "ਇਹ ਬੀਜ ਦੁਹਰਾਓ", "ਹੱਥ ਕ੍ਰਮਬੱਧ ਕਰੋ", "ਚਾਲਾਂ ਦਾ ਲਾਗ", "ਨਿਯਮ ਸਹਾਇਤਾ", "ਬੰਦ ਕਰੋ"],
    "jv": ["Bagian anyar", "Baleni wiji iki", "Urutake tangan", "Log trick", "Bantuan aturan", "Tutup"],
    "ms": ["Edaran baharu", "Ulang benih ini", "Susun tangan", "Log helah", "Bantuan peraturan", "Tutup"],
    "tl": ["Bagong deal", "Ulitin ang seed na ito", "Ayusin ang kamay", "Talaan ng trick", "Tulong sa patakaran", "Isara"],
    "vi": ["Chia bài mới", "Chơi lại hạt giống này", "Sắp xếp bài", "Nhật ký ván", "Trợ giúp luật", "Đóng"],
    "th": ["แจกไพ่ใหม่", "เล่นซ้ำเมล็ดนี้", "เรียงไพ่ในมือ", "บันทึกหมาก", "ช่วยเหลือกติกา", "ปิด"],
    "id": ["Bagian baru", "Ulangi benih ini", "Urutkan kartu", "Log trik", "Bantuan aturan", "Tutup"],
    "tr": ["Yeni el", "Bu tohumu yeniden oynat", "Eli sırala", "El kaydı", "Kural yardımı", "Kapat"],
    "pl": ["Nowe rozdanie", "Powtórz to ziarno", "Posortuj rękę", "Dziennik lew", "Pomoc zasad", "Zamknij"],
    "nl": ["Nieuwe deal", "Deze seed opnieuw", "Hand sorteren", "Slagenlogboek", "Spelregels helpen", "Sluiten"],
    "el": ["Νέα μοιρασιά", "Επανάληψη αυτού του σπόρου", "Ταξινόμηση χεριού", "Αρχείο λεβέδων", "Βοήθεια κανόνων", "Κλείσιμο"],
    "he": ["חלוקה חדשה", "שחזור הזרע הזה", "מיון היד", "יומן לקיחות", "עזרה בחוקים", "סגור"],
    "fa": ["پخش جدید", "تکرار این بذر", "مرتب کردن دست", "گزارش دست‌ها", "راهنمای قوانین", "بستن"],
    "ur": ["نئی تقسیم", "یہ بیج دہرائیں", "ہاتھ ترتیب دیں", "چالوں کا ریکارڈ", "قواعد کی مدد", "بند کریں"],
    "sw": ["Mgawanyo mpya", "Rudia mbegu hii", "Panga mkono", "Kumbukumbu ya mikono", "Msaada wa sheria", "Funga"],
    "yo": ["Pín tuntun", "Tún irugbin yìí ṣe", "Tò ọwọ́", "Ìwé àkọsílẹ̀", "Ìrànwọ́ òfin", "Pa"],
    "ig": ["Nkesa ọhụrụ", "Megharịa mkpụrụ a", "Hazi aka", "Ndekọ egwuregwu", "Enyemaka iwu", "Mechie"],
    "la": ["Nova distributio", "Hanc seminem repete", "Manum ordina", "Commentarius manuum", "Auxilium regularum", "Claude"],
    "grc": ["Νέα διανομή", "Τοῦτο τὸ σπέρμα αὖθις", "Χεῖρα τάξον", "Δέλτος τῶν λήψεων", "Βοήθεια κανόνων", "Κλεῖσον"],
    "non": ["Ný skipting", "Endurtak þetta sáð", "Raða hendi", "Bók um tekin", "Hjálp um reglur", "Loka"],
    "ca": ["Nova repartició", "Repeteix aquesta llavor", "Ordena la mà", "Registre de bases", "Ajuda de regles", "Tanca"],
    "eu": ["Banaketa berria", "Errepikatu hazi hau", "Eskua ordenatu", "Bazken erregistroa", "Arauen laguntza", "Itxi"],
    "gl": ["Nova repartición", "Repite esta semente", "Ordena a man", "Rexistro de bazas", "Axuda das regras", "Pechar"],
    "oc": ["Novèla distribucion", "Repetís aquesta grana", "Ordena la man", "Jornal de las presas", "Ajuda de règlas", "Tampar"],
    "wa": ["Noûf dene", "Rfé l' grinne ci", "Rindjî l' mwin", "Djaernal des plis", "Aidance des rîles", "Clôre"],
    "fy": ["Nije deal", "Dizze seed opnij", "Hân sortearje", "Slachloch", "Spulregels help", "Slute"],
    "br": ["Rannadenn nevez", "Adc'hoari ar greunenn-mañ", "Urzhiañ an dorn", "Renabl an taolioù", "Skoazell ar reolennoù", "Serriñ"],
    "co": ["Nova spartera", "Ripeti sta sumente", "Ordina a manu", "Registru di e prese", "Aiutu di e regule", "Chjode"],
    "sc": ["Partzia noa", "Torra a fàghere custu seme", "Ordena sa manu", "Registru de sas presas", "Ajudu de sas règulas", "Serra"],
    "vec": ["Man nova", "Ripeti sto seme", "Ordina ła man", "Registro de łe prexe", "Ajeto regołe", "Sera"],
    "sr": ["Ново дељење", "Понови ово семе", "Уреди руку", "Дневник штајгова", "Помоћ за правила", "Затвори"],
    "hr": ["Novo dijeljenje", "Ponovi ovo sjeme", "Posloži ruku", "Dnevnik štihova", "Pomoć za pravila", "Zatvori"],
    "bs": ["Novo dijeljenje", "Ponovi ovo sjeme", "Poredaj ruku", "Dnevnik štihova", "Pomoć za pravila", "Zatvori"],
    "sl": ["Nova delitev", "Ponovi to seme", "Razvrsti roko", "Dnevnik vzetkov", "Pomoč pri pravilih", "Zapri"],
    "mk": ["Ново делење", "Повтори го ова семе", "Подреди рака", "Дневник на фаќања", "Помош за правилата", "Затвори"],
    "bg": ["Ново раздаване", "Повтори това семе", "Подреди ръка", "Дневник на взятките", "Помощ за правилата", "Затвори"],
    "ro": ["Mână nouă", "Repetă această sămânță", "Sortează mâna", "Jurnalul levăturilor", "Ajutor pentru reguli", "Închide"],
    "hu": ["Új osztás", "E magnak az ismétlése", "Kéz rendezése", "Ütésnapló", "Szabálysúgó", "Bezárás"],
    "cs": ["Nové rozdání", "Zopakovat toto semeno", "Seřadit ruku", "Deník zdvihů", "Nápověda pravidel", "Zavřít"],
    "sk": ["Nové rozdanie", "Zopakovať toto semeno", "Zoradiť ruku", "Denník zdvihov", "Pomocník pravidiel", "Zavrieť"],
    "et": ["Uus jagamine", "Korda seda seemet", "Sorteeri käsi", "Tihide logi", "Reeglite abi", "Sulge"],
    "lv": ["Jauns sadalījums", "Atkārtot šo sēklu", "Kārtot roku", "Kukuļu žurnāls", "Noteikumu palīdzība", "Aizvērt"],
    "lt": ["Naujas dalinimas", "Kartoti šią sėklą", "Rikiuoti ranką", "Ėjimų žurnalas", "Taisyklių pagalba", "Uždaryti"],
    "fi": ["Uusi jako", "Toista tämä siemen", "Järjestä käsi", "Tikkiloki", "Sääntöapu", "Sulje"],
    "sv": ["Ny giv", "Spela om detta frö", "Sortera handen", "Stickslogg", "Regelhjälp", "Stäng"],
    "da": ["Ny giv", "Gentag dette frø", "Sortér hånden", "Stiklog", "Regelhjælp", "Luk"],
    "no": ["Ny giv", "Gjenta dette frøet", "Sorter hånden", "Stikklogg", "Regelhjelp", "Lukk"],
    "nn": ["Ny giv", "Gjenta dette frøet", "Sorter handa", "Stikklogg", "Regelhjelp", "Lat att"],
    "is": ["Ný gjöf", "Endurtaka þetta fræ", "Raða hendi", "Slagbók", "Hjálp með reglur", "Loka"],
    "fo": ["Nýggj gáva", "Endurtak hetta fræið", "Skipa hond", "Stikkbók", "Hjálp við reglum", "Lat aftur"],
    "sq": ["Dorëzim i ri", "Përsërit këtë farë", "Rendit dorën", "Regjistri i marrjeve", "Ndihmë për rregullat", "Mbyll"],
    "hy": ["Նոր բաժանում", "Կրկնել այս սերմը", "Դասավորել ձեռքը", "Վերցումների մատյան", "Կանոնների օգնություն", "Փակել"],
    "ka": ["ახალი დარიგება", "ამ თესლის გამეორება", "ხელის დალაგება", "აღების ჟურნალი", "წესების დახმარება", "დახურვა"],
    "az": ["Yeni paylama", "Bu toxumu təkrarla", "Əli sırala", "Götürmə jurnalı", "Qayda yardımı", "Bağla"],
    "kk": ["Жаңа тарату", "Осы тұқымды қайталау", "Қолды реттеу", "Алымдар журналы", "Ережелер көмегі", "Жабу"],
    "ky": ["Жаңы бөлүү", "Бул урукту кайталоо", "Колду иреттөө", "Алуулар журналы", "Эрежелер жардамы", "Жабуу"],
    "uz": ["Yangi tarqatish", "Bu urug'ni takrorlash", "Qo'lni tartiblash", "Olishlar jurnali", "Qoidalar yordami", "Yopish"],
    "tg": ["Тақсими нав", "Ин тухмро такрор кун", "Дастро тартиб деҳ", "Журнали гирифтанҳо", "Кумаки қоидаҳо", "Пӯшидан"],
    "tk": ["Täze paýlama", "Bu tohumy gaýtala", "Eli tertiple", "Alşlar žurnaly", "Düzgünler kömegi", "Ýap"],
    "mn": ["Шинэ тараалт", "Энэ үрийг давтах", "Гараа эрэмбэлэх", "Авалтын бүртгэл", "Дүрмийн тусламж", "Хаах"],
}

# Langues dont le test vérifie réellement les catégories plurielles CLDR.
PLURALS = {
    "en": ("nplurals=2; plural=(n != 1);", ["card", "cards"]),
    "fr": ("nplurals=2; plural=(n > 1);", ["carte", "cartes"]),
    "ru": (
        "nplurals=4; plural=(n%10==1 && n%100!=11 ? 0 : n%10>=2 && n%10<=4 "
        "&& (n%100<12 || n%100>14) ? 1 : n%10==0 || n%10>=5 && n%10<=9 "
        "|| n%100>=11 && n%100<=14 ? 2 : 3);",
        ["карта", "карты", "карт", "карты"],
    ),
    "ar": (
        "nplurals=6; plural=(n==0 ? 0 : n==1 ? 1 : n==2 ? 2 : n%100>=3 "
        "&& n%100<=10 ? 3 : n%100>=11 ? 4 : 5);",
        ["لا بطاقات", "بطاقة واحدة", "بطاقتان", "بطاقات", "بطاقة", "بطاقة"],
    ),
    "pl": (
        "nplurals=4; plural=(n==1 ? 0 : n%10>=2 && n%10<=4 && (n%100<12 "
        "|| n%100>14) ? 1 : n!=1 && (n%10==0 || n%10>=5 || n%10<=1 "
        "|| n%100>=12 && n%100<=14) ? 2 : 3);",
        ["karta", "karty", "kart", "karty"],
    ),
}


def header(code: str) -> str:
    lines = [
        'msgid ""',
        'msgstr ""',
        '"Project-Id-Version: The Infinite Arcana 0.8.0\\n"',
        f'"Language: {code}\\n"',
        '"MIME-Version: 1.0\\n"',
        '"Content-Type: text/plain; charset=UTF-8\\n"',
        '"Content-Transfer-Encoding: 8bit\\n"',
    ]
    if code in PLURALS:
        lines.append(f'"Plural-Forms: {PLURALS[code][0]}\\n"')
    return "\n".join(lines)


def build(code: str) -> str:
    strings = CATALOG[code]
    if len(strings) != len(KEYS):
        raise SystemExit(f"{code}: {len(strings)} chaînes pour {len(KEYS)} clés")
    blocks = [header(code)]
    for key, value in zip(KEYS, strings):
        blocks.append(f'msgid "{key}"\nmsgstr "{value}"')
    if code in PLURALS:
        forms = PLURALS[code][1]
        body = [f'msgid "carte"\nmsgid_plural "cartes"']
        for index, form in enumerate(forms):
            body.append(f'msgstr[{index}] "{form}"')
        blocks.append("\n".join(body))
    return "\n\n".join(blocks) + "\n"


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    for code in CATALOG:
        (OUT / f"{code}.po").write_text(build(code), encoding="utf-8")
    print(f"{len(CATALOG)} catalogues écrits dans {OUT}")


if __name__ == "__main__":
    main()
