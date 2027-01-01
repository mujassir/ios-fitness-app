# Arabic (Saudi dialect) translations for RunCheck.
# An Arabic sentence must not start with a Latin word such as "RunCheck":
# the first letter sets the paragraph direction, and the line comes out in
# the wrong order. Start with an Arabic word ("تطبيق RunCheck …").
# Run scripts/localization/build_catalogs.py after editing to rewrite the
# string catalogs. Friendly sentences use everyday Saudi wording; labels and
# units stay short and clear.

AR = {
    # Value + unit and other pure formats
    # The mark keeps the number before its unit, right to left ("٣٠ كم").
    "%@ %@": "\u200f%1$@ %2$@",
    "%@ %@: %@ %@. Average: %@ %@.": "%1$@ %2$@: %3$@ %4$@. المعدل: %5$@ %6$@.",
    "%@ kcal": "%@ سعرة",
    "%@ of %@": "%1$@ من %2$@",
    "%@ of %@ kcal": "%1$@ من %2$@ سعرة",
    "%@ sessions: %lld": "جلسات %1$@: %2$lld",
    "%@ steps": "%@ خطوة",
    "%@ – %@": "%1$@ – %2$@",
    "%@, %@": "%1$@، %2$@",
    "%@: %@": "%1$@: %2$@",
    "%@: %@ kilocalories": "%1$@: %2$@ سعرة حرارية",
    "%@: %@, %@": "%1$@: %2$@، %3$@",
    "%@: %@, %lld percent": "%1$@: %2$@، %3$lld بالمية",
    "%@: %lld steps": "%1$@: %2$lld خطوة",
    "%@–%@": "%1$@–%2$@",
    "%lld": "%lld",
    "%lld %@": "%1$lld %2$@",
    "%lld kg": "%lld كجم",
    "%lld lb": "%lld رطل",
    "%lld steps of %lld": "%1$lld خطوة من %2$lld",
    "%@ %lld%%": "%1$@ %2$lld%%",
    "%@ Goal": "هدف %@",
    "1.3.0": "1.3.0",
    "/km": "/كم",
    "/mi": "/ميل",
    "ft": "قدم",
    "kcal": "سعرة",
    "km": "كم",
    "km/h": "كم/س",
    "m": "م",
    "mi": "ميل",
    "min/km": "د/كم",
    "min/mi": "د/ميل",
    "mph": "ميل/س",
    "spm": "خطوة/د",
    "steps": "خطوة",
    "KM": "كم",
    "MI": "ميل",
    "TIME": "الوقت",
    "SPEED": "السرعة",

    # Modes, periods and tabs
    "Running": "الجري",
    "Jogging": "الهرولة",
    "Walk": "المشي",
    "Steps": "الخطوات",
    "Energy": "الطاقة",
    "Summary": "الملخص",
    "You": "إعداداتي",
    "Daily": "يومي",
    "Weekly": "أسبوعي",
    "Monthly": "شهري",
    "Week": "الأسبوع",
    "Month": "الشهر",
    "Today": "اليوم",
    "This Week": "هالأسبوع",
    "This Month": "هالشهر",
    "This week": "هالأسبوع",
    "This month": "هالشهر",
    "This week · %@": "هالأسبوع · %@",
    "Week %lld": "الأسبوع %lld",
    "Week of %@": "أسبوع %@",
    "Period": "الفترة",
    "Activity": "النشاط",
    "Kilometers": "كيلومتر",
    "Miles": "ميل",
    "System": "حسب الجوال",
    "Light": "فاتح",
    "Dark": "داكن",
    "Easy outdoor pace": "مشي خفيف برا البيت",
    "Steady light run": "جري خفيف ومنتظم",
    "Push for speed": "شد حيلك وزد السرعة",

    # Stats
    "Distance": "المسافة",
    "Time": "الوقت",
    "Pace": "الإيقاع",
    "Speed": "السرعة",
    "Tempo": "الخطوات بالدقيقة",
    "Cadence": "الخطوات بالدقيقة",
    "Avg": "المعدل",
    "Avg pace": "معدل الإيقاع",
    "Avg speed": "معدل السرعة",
    "Average": "المعدل",
    "Current": "الحالي",
    "Now": "الحين",
    "Total": "المجموع",
    "Series": "السلسلة",
    "Min": "الأقل",
    "Max": "الأعلى",
    "Top speed": "أعلى سرعة",
    "Best pace": "أفضل إيقاع",
    "Longest": "الأطول",
    "Active time": "وقت النشاط",
    "Daily avg": "معدل اليوم",
    "Best day": "أفضل يوم",
    "Sessions": "الجلسات",
    "By each day": "كل يوم لحاله",
    "Graph": "الرسم",
    "Chart": "الرسم البياني",
    "Each km": "كل كيلو",
    "Each mile": "كل ميل",
    "No activity": "ما فيه نشاط",
    "No activity yet for this day.": "ما فيه نشاط لهاليوم للحين.",
    "No activity yet for this week.": "ما فيه نشاط لهالأسبوع للحين.",
    "No activity yet this month.": "ما فيه نشاط هالشهر للحين.",
    "No jogs in this period.": "ما فيه هرولة بهالفترة.",
    "No runs in this period.": "ما فيه جري بهالفترة.",
    "No steady walks in this period. Moving around at home or in the office isn't listed as a session.":
        "ما فيه مشي منتظم بهالفترة. الحركة داخل البيت أو المكتب ما تنحسب جلسة.",
    "No minute data": "ما فيه بيانات بالدقيقة",
    "This session doesn’t have a speed series from Health.": "هالجلسة ما لها بيانات سرعة من تطبيق الصحة.",
    "Loading this day…": "جاري تحميل اليوم…",
    "Loading this week…": "جاري تحميل الأسبوع…",
    "Loading this month…": "جاري تحميل الشهر…",
    "Reading Health…": "نقرأ بيانات الصحة…",
    "Average is the 7 days before.": "المعدل محسوب من الـ٧ أيام اللي قبل.",
    "Average is the 4 weeks before.": "المعدل محسوب من الـ٤ أسابيع اللي قبل.",
    "You are doing less than usual.": "نشاطك أقل من العادة.",
    "You are doing fine.": "ماشي حالك، كمّل.",
    "Congrats, you are doing better than usual.": "مبروك! أداءك أحسن من العادة.",
    "Swipe left or right to change week": "اسحب يمين أو يسار عشان تغيّر الأسبوع",
    "Swipe left or right to change month": "اسحب يمين أو يسار عشان تغيّر الشهر",
    "Walk is under %@ km/h, jog is %@–%@ km/h, run is over %@ km/h. Sessions list steady walks over %@ min — not indoor wandering — plus jogs over %@ min and runs over %@ min. Casual movement still counts in the tiles when there is data.":
        "المشي أقل من %1$@ كم/س، والهرولة من %2$@ إلى %3$@ كم/س، والجري فوق %4$@ كم/س. الجلسات تشمل المشي المنتظم فوق %5$@ دقايق (مو الحركة داخل البيت)، والهرولة فوق %6$@ دقايق، والجري فوق %7$@ دقايق. الحركة العادية تنحسب في المربعات إذا فيه بيانات.",
    "… and %lld earlier": "… و%lld قبلها",
    "Last 7 days": "آخر ٧ أيام",
    "Last 7 days · %@": "آخر ٧ أيام · %@",
    "Current versus average": "الحالي مقارنة بالمعدل",

    # Goals
    "Goals": "الأهداف",
    "Goal": "الهدف",
    "Goal period": "فترة الهدف",
    "Goal reached": "حققت الهدف",
    "Goal reached!": "حققت الهدف!",
    "No goal": "بدون هدف",
    "No %@ goal set": "ما حطيت هدف لـ%@",
    "of %@ %@ goal": "من هدف %2$@ %1$@",
    "of %@ kcal": "من %@ سعرة",
    "of %@ steps": "من %@ خطوة",
    "Set Goal": "حط هدف",
    "Remove": "شيله",
    "Suggest Higher Goals": "اقترح أهداف أعلى",
    "Suggest higher goals": "اقتراح أهداف أعلى",
    "Ready for more?": "جاهز للأكثر؟",
    "Raise Goal": "ارفع الهدف",
    "You met your %@ goal on %lld of the last %lld days. Try %@ a day instead of %@?":
        "حققت هدف %1$@ في %2$lld من آخر %3$lld يوم. وش رايك تخليه %4$@ باليوم بدل %5$@؟",
    "Goals are shown for the tabs turned on above. Daily goals fill the rings in Daily view, weekly goals in Week view, and monthly goals in Month view. With Suggest Higher Goals on, Summary offers a goal about 10%% higher once you’ve met a daily goal on %lld of the last %lld days. Running and jogging goals start from your last 30 days.":
        "تطلع الأهداف للتبويبات اللي شغّلتها فوق. الأهداف اليومية تعبّي الحلقات في العرض اليومي، والأسبوعية في عرض الأسبوع، والشهرية في عرض الشهر. إذا شغّلت «اقترح أهداف أعلى»، الملخص يقترح عليك هدف أعلى بحوالي ١٠٪ إذا حققت هدفك اليومي في %1$lld من آخر %2$lld يوم. أهداف الجري والهرولة تبدأ من آخر ٣٠ يوم عندك.",

    # Settings
    "Tabs": "التبويبات",
    "Done": "تم",
    "Reorder": "رتّب",
    "Summary and You are always shown. Tap Reorder and drag to change the order of the tab bar, rings and goals. When the tabs don't all fit, swipe the tab bar to see the rest.":
        "«الملخص» و«إعداداتي» دايم موجودين. اضغط «رتّب» واسحب عشان تغيّر ترتيب التبويبات والحلقات والأهداف. إذا التبويبات ما وسعت كلها، اسحب شريط التبويبات وتشوف الباقي.",
    "Appearance": "المظهر",
    "Language": "اللغة",
    "Opens RunCheck in iPhone Settings. Tap Language there to pick English or Arabic.":
        "يفتح لك إعدادات RunCheck في الجوال. اضغط على «اللغة» هناك واختر العربية أو الإنجليزية.",
    "Units": "الوحدات",
    "Distance units": "وحدة المسافة",
    "Body weight": "وزنك",
    "Advanced": "إعدادات متقدمة",
    "How fast you move before RunCheck counts it as a jog or a run.": "السرعة اللي بعدها يحسب RunCheck حركتك هرولة أو جري.",
    "Jog starts at": "الهرولة تبدأ من",
    "Run starts at": "الجري يبدأ من",
    "Walk is under %@. Jog is %@–%@. Run is faster than %@.": "المشي أقل من %1$@. الهرولة من %2$@ إلى %3$@. الجري أسرع من %4$@.",
    "Apple Health": "تطبيق الصحة",
    "Available": "متوفر",
    "Access": "الصلاحية",
    "Yes": "إيه",
    "No": "لا",
    "Set up": "مفعّلة",
    "Not set up": "مو مفعّلة",
    "Waiting for Health…": "ننتظر تطبيق الصحة…",
    "Manage access in Health": "تحكم بالصلاحيات في تطبيق الصحة",
    "Allow Health access": "اسمح بالوصول لتطبيق الصحة",
    "Allow access": "اسمح بالوصول",
    "About": "عن التطبيق",
    "App": "التطبيق",
    "Platform": "الجهاز",
    "Version": "الإصدار",
    "Version %@": "الإصدار %@",
    "Rate RunCheck": "قيّم RunCheck",
    "What’s New": "وش الجديد",
    "What’s New in RunCheck": "وش الجديد في RunCheck",
    "Update to %@": "حدّث إلى %@",
    "Check for Updates": "دوّر على تحديثات",
    "Checking…": "جاري البحث…",
    "Up to date": "عندك آخر إصدار",
    "Couldn’t check": "ما قدرنا نتحقق",
    "Privacy Policy": "سياسة الخصوصية",
    "Support": "الدعم",
    "Shows daily steps plus walk, jog, and run sessions from Apple Health.": "يعرض خطواتك اليومية وجلسات المشي والهرولة والجري من تطبيق الصحة.",

    # Onboarding and alerts
    "RunCheck": "RunCheck",
    "Your walks, jogs, and runs — from Apple Health.": "مشيك وهرولتك وجريك — من تطبيق الصحة.",
    "Daily steps": "خطواتك اليومية",
    "Read today’s steps and walking distance from Apple Health.": "نقرأ خطواتك ومسافة مشيك اليوم من تطبيق الصحة.",
    "Walk, jog, and run sessions": "جلسات المشي والهرولة والجري",
    "Sorts your movement by speed and lists real sessions, not indoor wandering.": "نرتّب حركتك حسب السرعة ونعرض الجلسات الحقيقية، مو الحركة داخل البيت.",
    "Private by design": "خصوصيتك أولاً",
    "RunCheck only reads Apple Health. Nothing leaves your iPhone.": "تطبيق RunCheck يقرأ من تطبيق الصحة بس، ولا شي يطلع من جوالك.",
    "Continue": "كمّل",
    "Choose your tabs": "اختر تبويباتك",
    "Pick the modes you care about. You can change these any time in You → Tabs.": "اختر اللي يهمك. تقدر تغيّرها متى ما بغيت من إعداداتي ← التبويبات.",
    "Distance, pace and run sessions": "المسافة والإيقاع وجلسات الجري",
    "Easy-pace runs, tracked separately": "جري بإيقاع خفيف، ينحسب لحاله",
    "Steady walks that count as sessions": "مشي منتظم ينحسب جلسات",
    "Daily, weekly and monthly step goals": "أهداف خطوات لكل فترة",
    "Active energy against your kcal goal": "الطاقة النشطة مقابل هدف السعرات",
    "No Health data": "ما فيه بيانات صحية",
    "RunCheck can't read any steps or workouts. In Health, tap your profile, then Apps → RunCheck, and turn on all categories.":
        "تطبيق RunCheck ما يقدر يقرأ أي خطوات أو تمارين. في تطبيق الصحة اضغط على صورتك، بعدين التطبيقات ← RunCheck، وشغّل كل الفئات.",
    "Open Health": "افتح تطبيق الصحة",
    "Try Again": "جرّب مرة ثانية",
    "Not Now": "مو الحين",
    "Update available": "فيه تحديث جديد",
    "Update": "حدّث",
    "RunCheck %@ is on the App Store. You have %@.": "إصدار RunCheck %1$@ نزل في App Store، وعندك %2$@.",
    "Apple Health unavailable": "تطبيق الصحة مو متوفر",
    "Walk, jog, and run stats are read from Health on this iPhone.": "إحصائيات المشي والهرولة والجري نقرأها من تطبيق الصحة في هالجوال.",
    "Connect Apple Health": "اربط تطبيق الصحة",
    "Allow Steps, Distance, Energy, and Workouts so Stats can fill in.": "اسمح بالخطوات والمسافة والطاقة والتمارين عشان تتعبّى الإحصائيات.",
    "Apple Health is not available on this device.": "تطبيق الصحة مو متوفر في هالجهاز.",
    "Turn on Steps, Distance, Walking Speed, Running Speed, Energy, and Workouts in Health, then tap Allow.":
        "شغّل الخطوات والمسافة وسرعة المشي وسرعة الجري والطاقة والتمارين في تطبيق الصحة، بعدين اضغط «سماح».",
    "This install is missing the HealthKit capability. In Xcode choose Signing & Capabilities → + Capability → HealthKit, then run again.":
        "هالنسخة ناقصها صلاحية HealthKit. في Xcode اختر Signing & Capabilities ← + Capability ← HealthKit وشغّلها مرة ثانية.",
    "Could not save this workout to Apple Health.": "ما قدرنا نحفظ هالتمرين في تطبيق الصحة.",

    # Sharing
    "Share": "شارك",
    "Share %@": "شارك %@",

    # Widgets
    "Edit the widget and tick at least one mode.": "عدّل الأداة واختر نوع نشاط واحد على الأقل.",

    # What's New
    "Smarter widgets": "أدوات أذكى",
    "Pick Daily, Weekly or Monthly and the modes to show. Tap a widget to open RunCheck on that period.":
        "اختر يومي أو أسبوعي أو شهري والأنشطة اللي تبيها. اضغط على الأداة ويفتح لك RunCheck على نفس الفترة.",
    "Rings at a glance": "الحلقات بنظرة وحدة",
    "Small and medium widgets show a ring for each mode, with today’s, this week’s or this month’s progress.":
        "الأدوات الصغيرة والمتوسطة تعرض حلقة لكل نشاط، بتقدّمك اليوم أو هالأسبوع أو هالشهر.",
    "Look back by month": "ارجع للشهور اللي فاتت",
    "Month shows buttons for this month and the three before it, and the rings list just your totals.":
        "عرض الشهر فيه أزرار لهالشهر والثلاثة اللي قبله، والحلقات تعرض مجاميعك بس.",
    "To add one, touch and hold the Home Screen, tap Edit, then Add Widget, and choose RunCheck.":
        "عشان تضيف وحدة، اضغط مطوّل على الشاشة الرئيسية، بعدين «تعديل» ثم «إضافة أداة»، واختر RunCheck.",
    "Easier goals to start": "أهداف أسهل للبداية",
    "RunCheck in Arabic": "صار RunCheck بالعربي",
    "The whole app now reads in Arabic, right to left, with numbers in your iPhone’s format. To switch, go to You → Language.":
        "التطبيق كله صار بالعربي ومن اليمين لليسار، والأرقام حسب إعدادات جوالك. عشان تغيّر اللغة، روح إعداداتي ← اللغة.",
    "New goals start at 4,000 steps a day, with walk and energy goals to match. Running and jogging goals start from your last 30 days when you set them.":
        "الأهداف الجديدة تبدأ من ٤٬٠٠٠ خطوة باليوم، ومعها أهداف مشي وطاقة تناسبها. وأهداف الجري والهرولة تبدأ من آخر ٣٠ يوم لما تحطها.",
    "Simpler settings": "إعدادات أبسط",
    "Pace settings moved to You → Advanced, and Check for Updates now tells you when you’re up to date.":
        "إعدادات السرعة صارت في إعداداتي ← إعدادات متقدمة، و«دوّر على تحديثات» يعلمك إذا عندك آخر إصدار.",
    "Turn it on in You → Goals. Once you meet a daily goal on most days, RunCheck offers one about 10% higher.":
        "شغّلها من إعداداتي ← الأهداف. إذا حققت هدفك اليومي أغلب الأيام، RunCheck يقترح عليك هدف أعلى بحوالي ١٠٪.",
    # Sleep tab
    "%@ – %@, %@": "%1$@ – %2$@، %3$@",
    "%lld of %lld": "%1$lld من %2$lld",
    "Sleep": "النوم",
    "Time asleep, sleep stages and bedtimes": "مدة النوم ومراحله ومواعيده",
    "Sleep per night": "النوم بالليلة",
    "Awake": "صاحي",
    "REM": "حركة العين السريعة",
    "Core": "أساسي",
    "Deep": "عميق",
    "Asleep": "نايم",
    "In Bed": "بالسرير",
    "Bedtime": "موعد النوم",
    "Wake Up": "موعد الصحيان",
    "Wake up": "الصحيان",
    "Woke Up": "صحيت",
    "times": "مرات",
    "Efficiency": "كفاءة النوم",
    "Consistency": "الانتظام",
    "min": "دقيقة",
    "nights": "ليالي",
    "Goal Met": "حققت الهدف",
    "Avg In Bed": "معدل وقتك بالسرير",
    "Avg Bedtime": "معدل موعد النوم",
    "Avg Wake Up": "معدل موعد الصحيان",
    "Avg bedtime": "معدل موعد النوم",
    "Avg wake up": "معدل موعد الصحيان",
    "asleep of %@": "نوم من أصل %@",
    "average night of %@": "معدل الليلة من أصل %@",
    "Sleep stages": "مراحل النوم",
    "Stages": "المراحل",
    "Average stages": "معدل المراحل",
    "Average night": "معدل الليلة",
    "Time asleep": "مدة النوم",
    "Time asleep each night": "مدة النوم كل ليلة",
    "Sleep schedule": "مواعيد النوم",
    "By each night": "كل ليلة لحالها",
    "Night": "الليلة",
    "Stage": "المرحلة",
    "Hours": "الساعات",
    "Start": "البداية",
    "End": "النهاية",
    "No sleep data": "ما فيه بيانات نوم",
    "Add Anyway": "أضفه على كل حال",
    "RunCheck can't find any sleep in Apple Health from the last 90 days. Sleep is recorded by an Apple Watch worn to bed, the iPhone Sleep Focus schedule, or another sleep app. If it's there, check that Sleep is turned on in Health → your profile → Apps → RunCheck. Add the Sleep tab anyway?":
        "تطبيق RunCheck ما لقى أي نوم في تطبيق الصحة خلال آخر ٩٠ يوم. النوم يتسجّل من ساعة Apple Watch تلبسها وقت النوم، أو جدول تركيز النوم في الآيفون، أو أي تطبيق نوم ثاني. إذا عندك بيانات نوم، تأكد إن النوم مفعّل في تطبيق الصحة ← ملفك ← التطبيقات ← RunCheck. تبي تضيف تبويب النوم على كل حال؟",
    "No sleep recorded for this night.": "ما فيه نوم مسجّل لهالليلة.",
    "No sleep recorded for this week.": "ما فيه نوم مسجّل لهالأسبوع.",
    "No sleep recorded for this month.": "ما فيه نوم مسجّل هالشهر.",
    "Sleep comes from Apple Health: an Apple Watch worn to bed, the iPhone Sleep Focus schedule, or another sleep app.":
        "بيانات النوم تجي من تطبيق الصحة: من ساعة Apple Watch تلبسها وقت النوم، أو جدول تركيز النوم في الآيفون، أو أي تطبيق نوم ثاني.",
    # Sleep tab, issue #32
    "%lld wake-ups": "مرات الصحيان: %lld",
    "Hours vs. needed": "نومك مقابل احتياجك",
    "Sleep needed": "النوم اللي تحتاجه",
    "Sleep goal": "هدف النوم",
    "Active day": "يوم نشيط",
    "Sleep debt": "دين النوم",
    "Usual %@": "المعتاد %@",
    "Avg %@": "المعدل %@",
    "Your usual range": "معدلك المعتاد",
    "usually %@ to %@": "عادةً من %1$@ إلى %2$@",
    "Restorative sleep": "النوم المريح",
    "Deep and REM together": "العميق وحركة العين السريعة مع بعض",
    "Restorative sleep each night": "النوم المريح كل ليلة",
    "Naps": "القيلولة",
    "Naps count toward sleep debt, not toward the night's time asleep.":
        "القيلولة تنحسب من دين النوم، بس ما تنحسب من مدة نوم الليلة.",
    "Time short of your goal over the past week, less any extra sleep.":
        "الوقت اللي نقص عن هدفك خلال الأسبوع اللي فات، بعد ما ننقص منه أي نوم زيادة.",
    # You → Goals, sleep needed tonight
    "Sleep needed tonight: %@": "النوم اللي تحتاجه الليلة: %@",
    "Sleep needed tonight: %@ (%@)": "النوم اللي تحتاجه الليلة: %1$@ (%2$@)",
    "+%@ active day": "+%@ ليوم نشيط",
    "+%@ sleep debt": "+%@ دين نوم",
    # What's New 1.4.1
    "New Sleep tab": "تبويب النوم الجديد",
    "See each night’s sleep stages, bedtime, wake-up and time awake. Turn it on in You → Tabs.":
        "شوف مراحل نومك كل ليلة، وموعد نومك وصحيانك، وكم صحيت. شغّله من إعداداتي ← التبويبات.",
    "Sleep by week and month": "نومك بالأسبوع والشهر",
    "Week and Month chart your time asleep each night, with your average bedtime, wake-up and how steady your schedule is.":
        "عرض الأسبوع والشهر يرسم لك مدة نومك كل ليلة، مع معدل موعد نومك وصحيانك ومدى انتظام مواعيدك.",
    "A sleep goal": "هدف للنوم",
    "Set the hours you want each night in You → Goals, and see how many nights you reached it.":
        "حدد كم ساعة تبي تنام كل ليلة من إعداداتي ← الأهداف، وشوف كم ليلة حققته.",
}

# Count strings with Arabic plural forms (zero, one, two, few, many, other)
# and the English singular. Keys are the extracted catalog keys.
PLURALS = {
    "%lld sessions": {
        "en": {"one": "%lld session", "other": "%lld sessions"},
        "ar": {
            "zero": "ما فيه جلسات",
            "one": "جلسة وحدة",
            "two": "جلستين",
            "few": "%lld جلسات",
            "many": "%lld جلسة",
            "other": "%lld جلسة",
        },
    },
    "%lld steps": {
        "en": {"one": "%lld step", "other": "%lld steps"},
        "ar": {
            "zero": "%lld خطوة",
            "one": "خطوة وحدة",
            "two": "خطوتين",
            "few": "%lld خطوات",
            "many": "%lld خطوة",
            "other": "%lld خطوة",
        },
    },
}

# Siri and Shortcuts (issue #15)
AR.update({
    "Steps Today": "خطوات اليوم",
    "Energy Today": "طاقة اليوم",
    "Goal Progress": "تقدّم الهدف",
    "Open Tab": "افتح تبويب",
    "Tab": "التبويب",
    "Walking": "المشي",
    "Walked": "مشيت",
    "Jog": "هرولة",
    "Jogged": "هرولت",
    "Run": "جري",
    "Ran": "جريت",
    "Step": "خطوة",
    "Calories": "السعرات",
    "today": "اليوم",
    "this week": "هالأسبوع",
    "this month": "هالشهر",
    "No goal set": "ما فيه هدف",
    "%@": "%@",
    "%@ · %@": "%1$@ · %2$@",
    "%@ · %lld%%": "%1$@ · %2$lld%%",
    "%@ %@: %@, %lld%% of your goal.": "%1$@ %2$@: %3$@، يعني %4$lld%% من هدفك.",
    "%@ %@: %@. No goal set.": "%1$@ %2$@: %3$@. ما حطيت هدف لها.",
    "You've taken %@ steps today, %lld%% of your goal.": "مشيت اليوم %1$@ خطوة، يعني %2$lld%% من هدفك.",
    "You've burned %@ today, %lld%% of your goal.": "حرقت اليوم %1$@، يعني %2$lld%% من هدفك.",
    "${activity} distance ${period}": "مسافة ${activity} ${period}",
    "${goal} goal progress ${period}": "تقدّم هدف ${goal} ${period}",
    "Open ${tab} for ${period}": "افتح ${tab} لـ ${period}",
    "Open RunCheck to set it up and allow Apple Health.": "افتح تطبيق RunCheck عشان تجهزه وتسمح له يقرأ من تطبيق الصحة.",
    "RunCheck needs access to Apple Health. Open RunCheck to allow it.": "تطبيق RunCheck يحتاج يوصل لتطبيق الصحة. افتحه واسمح له.",
    "RunCheck can't read any steps or workouts from Apple Health. Open RunCheck to turn on access.": "تطبيق RunCheck ما يقدر يقرأ أي خطوات أو تمارين من تطبيق الصحة. افتحه وشغّل الوصول.",
    "Opens RunCheck on a tab, showing today, this week or this month.": "يفتح تطبيق RunCheck على تبويب، ويعرض اليوم أو هالأسبوع أو هالشهر.",
    "Returns how far along you are with a daily, weekly or monthly goal, as a percentage.": "يعطيك وين وصلت في هدفك اليومي أو الأسبوعي أو الشهري، كنسبة مئوية.",
    "Returns how far you walked, jogged or ran today, this week or this month.": "يعطيك كم مشيت أو هرولت أو جريت اليوم أو هالأسبوع أو هالشهر.",
    "Returns how many steps you've taken today, from Health.": "يعطيك كم خطوة مشيت اليوم، من تطبيق الصحة.",
    "Returns the active energy you've burned today, in kilocalories.": "يعطيك الطاقة النشطة اللي حرقتها اليوم، بالسعرات.",
})

# Siri phrases, written to Stride/Resources/AppShortcuts.xcstrings. Every
# phrase in RunCheckShortcuts needs one, with ${applicationName} kept.
SHORTCUT_PHRASES = {
    "How many steps have I taken in ${applicationName}": "كم خطوة مشيت في ${applicationName}",
    "My steps in ${applicationName}": "خطواتي في ${applicationName}",
    "${applicationName} steps today": "خطوات اليوم في ${applicationName}",
    "Steps today in ${applicationName}": "كم خطوة اليوم في ${applicationName}",
    "${applicationName} ${activity} distance": "مسافة ${activity} في ${applicationName}",
    "How far have I been ${activity} in ${applicationName}": "كم مسافة ${activity} في ${applicationName}",
    "${applicationName} goal progress": "تقدّم هدفي في ${applicationName}",
    "How close am I to my goal in ${applicationName}": "كم باقي على هدفي في ${applicationName}",
    "${applicationName} ${goal} goal": "هدف ${goal} في ${applicationName}",
    "${applicationName} goal progress ${period}": "تقدّم هدفي ${period} في ${applicationName}",
    "${applicationName} energy today": "طاقة اليوم في ${applicationName}",
    "How many calories have I burned in ${applicationName}": "كم سعرة حرقت في ${applicationName}",
    "Open ${tab} in ${applicationName}": "افتح ${tab} في ${applicationName}",
    "Show ${tab} in ${applicationName}": "وريني ${tab} في ${applicationName}",
}

# Step streak (issue #22)
AR.update({
    "Best": "الأفضل",
    "Step streak": "سلسلة الخطوات",
    "Step Streak": "سلسلة الخطوات",
    "Goal met today. Keep it going tomorrow.": "حققت هدفك اليوم. كمّل بكرة.",
    "Reach %@ steps today to keep it going.": "امشِ %@ خطوة اليوم عشان تكمّل السلسلة.",
    "Reach %@ steps today to start a streak.": "امشِ %@ خطوة اليوم عشان تبدأ سلسلة.",
})
PLURALS.update({
    "%lld days": {
        "en": {"one": "%lld day", "other": "%lld days"},
        "ar": {
            "zero": "%lld يوم",
            "one": "يوم واحد",
            "two": "يومين",
            "few": "%lld أيام",
            "many": "%lld يوم",
            "other": "%lld يوم",
        },
    },
    "Step streak: %lld days": {
        "en": {"one": "Step streak: %lld day", "other": "Step streak: %lld days"},
        "ar": {
            "zero": "سلسلة الخطوات: %lld يوم",
            "one": "سلسلة الخطوات: يوم واحد",
            "two": "سلسلة الخطوات: يومين",
            "few": "سلسلة الخطوات: %lld أيام",
            "many": "سلسلة الخطوات: %lld يوم",
            "other": "سلسلة الخطوات: %lld يوم",
        },
    },
})

# Sleep streak (issue #32)
AR.update({
    "Sleep streak": "سلسلة النوم",
    "Last night met your goal. Keep it going tonight.": "البارحة حققت هدفك. كمّل الليلة.",
    "Last night was short of %@. Sleep %@ tonight to start again.":
        "البارحة نمت أقل من %1$@. نام %2$@ الليلة عشان تبدأ من جديد.",
    "Last night isn't in Health yet. Your streak stands until it is.":
        "نوم البارحة ما وصل تطبيق الصحة للحين. سلسلتك محفوظة لين يوصل.",
    "Sleep %@ tonight to start a streak.": "نام %@ الليلة عشان تبدأ سلسلة.",
})
PLURALS.update({
    "%lld nights": {
        "en": {"one": "%lld night", "other": "%lld nights"},
        "ar": {
            "zero": "%lld ليلة",
            "one": "ليلة وحدة",
            "two": "ليلتين",
            "few": "%lld ليالي",
            "many": "%lld ليلة",
            "other": "%lld ليلة",
        },
    },
})

# Sleep in the Home Screen widget (issue #32)
AR.update({
    "No sleep recorded": "ما فيه نوم مسجّل",
    "%@ a night of %@": "%1$@ بالليلة من %2$@",
})

# Step length and weight from Health (issue #20) and What's New 1.5.0
AR.update({
    "%lld cm": "%lld سم",
    "%lld in": "%lld إنش",
    "Body": "الجسم",
    "Use weight from Health": "استخدم وزنك من تطبيق الصحة",
    "Walking step length": "طول خطوة المشي",
    "Weight is the latest in Apple Health. Turn this off to enter your own.": "الوزن هو آخر وزن في تطبيق الصحة. طفّ هذا الخيار إذا تبي تدخل وزنك بنفسك.",
    "Apple Health has no weight, so RunCheck uses the one above.": "ما فيه وزن في تطبيق الصحة، عشان كذا تطبيق RunCheck يستخدم الوزن اللي فوق.",
    "RunCheck uses the weight above for energy.": "تطبيق RunCheck يستخدم الوزن اللي فوق لحساب الطاقة.",
    "Step length is your 30-day average in Apple Health, used for distance from steps.": "طول الخطوة هو معدلك آخر 30 يوم في تطبيق الصحة، ونستخدمه نحسب المسافة من خطواتك.",
    "Apple Health has no step length yet, so RunCheck uses a standard one. iPhone records it as you walk.": "ما فيه طول خطوة في تطبيق الصحة للحين، عشان كذا نستخدم طول عادي. الآيفون يسجّله وأنت تمشي.",
    "Ask Siri": "اسأل Siri",
    "Ask Siri for your steps, distance, energy or goal progress, or use them in Shortcuts. Try “How many steps have I taken in RunCheck”.": "اسأل Siri عن خطواتك أو مسافتك أو طاقتك أو وين وصلت في هدفك، أو استخدمها في الاختصارات. جرّب «كم خطوة مشيت في RunCheck».",
    "Step streaks": "سلاسل الخطوات",
    "Summary counts the days in a row you reach your step goal, and your best streak. Widgets can show it too.": "الملخص يحسب كم يوم ورا بعض وصلت فيه هدف خطواتك، وأفضل سلسلة لك. والودجت تقدر تعرضها بعد.",
    "Your step length and weight": "طول خطوتك ووزنك",
    "Distance from steps now uses your step length from Apple Health, and energy uses your latest weight. Change it in You → Body.": "المسافة من الخطوات صارت تستخدم طول خطوتك من تطبيق الصحة، والطاقة تستخدم آخر وزن لك. غيّرها من إعداداتي ← الجسم.",
    "To show your streak on a widget, touch and hold the widget, tap Edit Widget, and turn on Step Streak.": "عشان تعرض السلسلة في الودجت، اضغط مطولاً على الودجت، واختر تعديل الودجت، وشغّل سلسلة الخطوات.",
})

# Personal bests (#35), Year in Review (#34), sleep and activity (#39)
AR.update({
    "Highlights": "أبرز الإنجازات",
    "Personal best": "أفضل رقم لك",
    "Personal bests": "أفضل أرقامك",
    "Personal bests set": "أرقام قياسية جديدة",
    "Days and weeks": "الأيام والأسابيع",
    "Fastest km": "أسرع كيلو",
    "Fastest mile": "أسرع ميل",
    "Fastest 5 km": "أسرع ٥ كم",
    "Fastest 10 km": "أسرع ١٠ كم",
    "Longest run": "أطول جري",
    "Longest jog": "أطول هرولة",
    "Longest walk": "أطول مشي",
    "Most steps in a day": "أكثر خطوات في يوم",
    "Most steps in a week": "أكثر خطوات في أسبوع",
    "Most distance in a day": "أطول مسافة في يوم",
    "No personal bests yet. They appear here once Apple Health has walks, jogs or runs.":
        "ما عندك أرقام قياسية للحين. بتطلع هنا أول ما يصير في تطبيق الصحة مشي أو هرولة أو جري.",
    "From your sessions and daily totals in Apple Health over the last year. Records stay on this iPhone, so older ones are kept. Fastest times come from runs and jogs.":
        "من جلساتك ومجاميعك اليومية في تطبيق الصحة خلال آخر سنة. الأرقام تنحفظ على هذا الآيفون، فالقديمة ما تضيع. أسرع الأوقات تنحسب من الجري والهرولة.",
    "Reading a year of Health data…": "نقرأ بيانات سنة من تطبيق الصحة…",
    "Year": "السنة",
    "Year in Review": "ملخص السنة",
    "Your %@": "سنتك %@",
    "Your %@ in review": "ملخص سنتك %@",
    "Steps, distance, best month and personal bests.": "خطواتك ومسافتك وأفضل شهر وأرقامك القياسية.",
    "That's %@ steps a day on average.": "يعني معدلك %@ خطوة باليوم.",
    "Active days": "أيام النشاط",
    "Step goal met": "حققت هدف الخطوات",
    "Sleep goal met": "حققت هدف النوم",
    "days": "يوم",
    "Walking, jogging and running": "المشي والهرولة والجري",
    "Sessions: %lld": "الجلسات: %lld",
    "Best month": "أفضل شهر",
    "Most active day": "أنشط يوم",
    "%@ steps on average": "معدل %@ خطوة",
    "Longest step streak": "أطول سلسلة خطوات",
    "No activity recorded in %@.": "ما فيه نشاط مسجّل في %@.",
    "The Year in Review comes from steps, walks, jogs, runs and sleep in Apple Health.":
        "ملخص السنة مأخوذ من خطواتك ومشيك وهرولتك وجريك ونومك في تطبيق الصحة.",
    "Close": "سكّر",
    "Sleep and activity": "النوم والنشاط",
    "On days you reach your step goal, you sleep %@ longer that night.":
        "في الأيام اللي توصل فيها هدف خطواتك، تنام %@ أكثر في ليلتها.",
    "On days you reach your step goal, you sleep %@ less that night.":
        "في الأيام اللي توصل فيها هدف خطواتك، تنام %@ أقل في ليلتها.",
    "After nights at your sleep goal, you take %@ more steps the next day.":
        "بعد الليالي اللي توصل فيها هدف نومك، تمشي %@ خطوة زيادة اليوم اللي بعده.",
    "After nights at your sleep goal, you take %@ fewer steps the next day.":
        "بعد الليالي اللي توصل فيها هدف نومك، تمشي %@ خطوة أقل اليوم اللي بعده.",
    "Your runs and jogs are %@ faster after nights at your sleep goal.":
        "جريك وهرولتك أسرع بـ %@ بعد الليالي اللي توصل فيها هدف نومك.",
    "Your runs and jogs are %@ slower after nights at your sleep goal.":
        "جريك وهرولتك أبطأ بـ %@ بعد الليالي اللي توصل فيها هدف نومك.",
    "From the last %lld days in Apple Health. A link isn't always the cause.":
        "من آخر %lld يوم في تطبيق الصحة. الارتباط مو دايم يعني إنه السبب.",
})

# What’s New 1.5.5 and 1.5.1, and the What's New list in You
AR.update({
    "Version %@ (this version)": "الإصدار %@ (هذا الإصدار)",
    "Your fastest km, 5 km and 10 km, longest run, jog and walk, and best step days and weeks. Sessions that set a record get a trophy.":
        "أسرع كيلو و٥ كم و١٠ كم، وأطول جري وهرولة ومشي، وأفضل أيامك وأسابيعك بالخطوات. والجلسة اللي تسجّل رقم قياسي تاخذ كأس.",
    "Your year in steps, distance, sessions, best month, streaks and sleep. Share it as a card, or look back at last year.":
        "سنتك بالخطوات والمسافة والجلسات وأفضل شهر والسلاسل والنوم. شاركها كبطاقة، أو ارجع وشوف السنة اللي قبل.",
    "The Sleep tab shows how your sleep links to your steps and run speed over the last 90 days.":
        "تبويب النوم يوريك كيف نومك مرتبط بخطواتك وسرعة جريك خلال آخر ٩٠ يوم.",
    "Find Personal bests and Year in Review in You → Highlights. In December and January, Summary shows your year too. With the Hijri calendar, it also shows your Hijri year as it ends.":
        "تلقى أفضل أرقامك وملخص السنة في إعداداتي ← أبرز الإنجازات. وفي ديسمبر ويناير، الملخص يعرض لك سنتك بعد. وإذا كان جوالك على التقويم الهجري، يعرض لك سنتك الهجرية بعد في آخرها.",
    "Sleep needed tonight": "النوم اللي تحتاجه الليلة",
    "Your sleep goal, plus a little more after an active day and half your sleep debt. See it in Sleep and in You → Goals.":
        "هدف نومك، وزيادة بسيطة بعد يوم نشيط، ونص دين النوم. تلقاه في النوم وفي إعداداتي ← الأهداف.",
    "More accurate nights": "ليالي أدق",
    "Naps are kept apart from your main sleep, one source is used when two record the same night, and new cards show naps, restorative sleep and sleep debt.":
        "القيلولة تنحسب بعيد عن نومك الأساسي، ولو مصدرين سجلوا نفس الليلة ناخذ من واحد بس، وفيه بطاقات جديدة للقيلولة والنوم المريح ودين النوم.",
    "Sleep streaks and widgets": "سلاسل النوم والودجت",
    "See the nights in a row you reach your sleep goal, and add a Sleep widget with last night or your average night.":
        "شوف كم ليلة ورا بعض حققت هدف نومك، وأضف ودجت النوم يعرض ليلة أمس أو معدل ليلتك.",
})

# Year in Review in the Hijri calendar
AR.update({
    "Gregorian": "ميلادي",
    "Hijri": "هجري",
    "Calendar": "التقويم",
    "%@ AH": "%@ هـ",
})

# More from Mujassir (1.5.6), race goal and Control Center (1.6.0)
AR.update({
    "More from Mujassir": "تطبيقات ثانية من Mujassir",
    "Offline music player": "مشغّل موسيقى بدون إنترنت",
    "Move videos to the cloud": "انقل الفيديو للسحابة",
    "Opens in the App Store": "يفتح في App Store",
    "5 km": "٥ كم",
    "10 km": "١٠ كم",
    "half marathon": "نص ماراثون",
    "marathon": "ماراثون",
    "race": "سباق",
    "Half marathon": "نص ماراثون",
    "Marathon": "ماراثون",
    "Custom": "مسافة ثانية",
    "Add a race": "أضف سباق",
    "Race": "السباق",
    "Race day": "يوم السباق",
    "Name (optional)": "الاسم (اختياري)",
    "Goal time": "الوقت المستهدف",
    "Goal pace": "الإيقاع المستهدف",
    "h": "س",
    "s": "ث",
    "RunCheck shows the days to go and your goal pace in the Running tab, and your running each week in its Week view. Your race stays on this iPhone.": "تطبيق RunCheck يعرض لك كم يوم باقي وإيقاعك المستهدف في تبويب الجري، وجريك كل أسبوع في عرض الأسبوع. سباقك ينحفظ على هذا الآيفون بس.",
    "Remove Race": "احذف السباق",
    "Save": "حفظ",
    "%@ is today": "%@ اليوم",
    "How did your %@ go?": "كيف كان %@؟",
    "No run at the race distance on race day. Tap to remove the race or add your next one.": "ما فيه جري بمسافة السباق يوم السباق. اضغط عشان تحذف السباق أو تضيف اللي بعده.",
    "Estimate": "التقدير",
    "Your time": "وقتك",
    "Running each week": "جريك كل أسبوع",
    "Weekly goal": "الهدف الأسبوعي",
    "Long run": "أطول جري",
    "Long run this week: %@": "أطول جري هالأسبوع: %@",
    "About the same as last week": "تقريبًا مثل الأسبوع اللي فات",
    "%@ more than last week": "أكثر من الأسبوع اللي فات بـ %@",
    "%@ less than last week": "أقل من الأسبوع اللي فات بـ %@",
    "Estimated race times": "أوقات السباق المتوقعة",
    "From your best 5 km or longer in the last 8 weeks. Estimates assume you train for the distance.": "من أفضل جري لك ٥ كم أو أكثر خلال آخر ٨ أسابيع. التقدير يفترض إنك تتمرن للمسافة.",
    "From your best 5 km or longer in the last 8 weeks. Estimates assume you train for the distance. Run 10 km or more to see a marathon estimate.": "من أفضل جري لك ٥ كم أو أكثر خلال آخر ٨ أسابيع. التقدير يفترض إنك تتمرن للمسافة. اجرِ ١٠ كم أو أكثر عشان تشوف تقدير الماراثون.",
    "From your best %@ on %@": "من أفضل %1$@ لك في %2$@",
    "Fastest half marathon": "أسرع نص ماراثون",
    "Fastest marathon": "أسرع ماراثون",
    "Race goal": "هدف السباق",
    "Add your race in You → Goals. The Running tab counts down the days and shows your goal time and pace.": "أضف سباقك من إعداداتي ← الأهداف. تبويب الجري يعد لك الأيام ويعرض وقتك وإيقاعك المستهدف.",
    "Race times": "أوقات السباق",
    "Personal bests now include your fastest half marathon and marathon, with estimated race times from your last 8 weeks.": "أفضل أرقامك صارت تشمل أسرع نص ماراثون وماراثون، مع أوقات سباق متوقعة من آخر ٨ أسابيع.",
    "The Running tab’s Week view shows your running each week and your long run, against your weekly goal.": "عرض الأسبوع في تبويب الجري يوريك جريك كل أسبوع وأطول جري، مقارنة بهدفك الأسبوعي.",
    "Control Center": "مركز التحكم",
    "Add RunCheck to Control Center or the Action button to see today’s steps or open a tab.": "أضف RunCheck لمركز التحكم أو زر الإجراءات عشان تشوف خطوات اليوم أو تفتح تبويب.",
    "Add your race in You → Goals → Race. To add a RunCheck control, open Control Center, tap +, then Add a Control.": "أضف سباقك من إعداداتي ← الأهداف ← السباق. وعشان تضيف تحكم RunCheck، افتح مركز التحكم واضغط + ثم «إضافة عنصر تحكم».",
    "Open RunCheck": "افتح RunCheck",
    "Shows today's steps. Tap to open Steps in RunCheck.": "يعرض خطواتك اليوم. اضغط عشان تفتح الخطوات في RunCheck."
})

# Counts inside a sentence with another value: the sentence with %#@name@
# where the count goes, then the count's own forms.
SUBSTITUTIONS = {
    "%@ in %lld days": {
        "name": "days",
        "argNum": 2,
        "en": ("%1$@ in %#@days@", {"one": "%arg day", "other": "%arg days"}),
        "ar": ("%1$@ بعد %#@days@", {
            "zero": "%arg يوم",
            "one": "يوم واحد",
            "two": "يومين",
            "few": "%arg أيام",
            "many": "%arg يوم",
            "other": "%arg يوم",
        }),
    },
}

# Race events, training plan, guide and reminders (1.6.1)
AR.update({
    "%@ is tomorrow": "%@ بكرة",
    "New Race tab": "تبويب السباق الجديد",
    "See how your past races went, with splits and tips for the next one. Turn it on in You → Tabs.":
        "شوف كيف كانت سباقاتك السابقة، مع المراحل ونصايح للسباق الجاي. شغّله من إعداداتي ← التبويبات.",
    "A target for each week up to race day, with a preparation guide and reminders. In Saudi Arabia, set up the Riyadh Marathon from Summary.":
        "هدف لكل أسبوع لين يوم السباق، مع دليل تجهيز وتذكيرات. وفي السعودية، جهّز لماراثون الرياض من الملخص.",
    "Add a plan": "أضف خطة",
    "Arrive early enough to warm up and queue.": "وصّل بدري عشان يمديك تسخّن وتوقف في الدور.",
    "Base": "الأساس",
    "Build": "الزيادة",
    "Check your start time and how you'll get there.": "تأكد من وقت انطلاقك وكيف بتوصل.",
    "Day before and race morning": "اليوم اللي قبل وصباح السباق",
    "Days to go": "الأيام الباقية",
    "Drink regularly on hot days and long runs.": "اشرب موية بانتظام في الأيام الحارة والجري الطويل.",
    "Easy running, so your legs get used to it.": "جري خفيف عشان تتعود رجولك.",
    "Eat familiar food the day before.": "كل أكل متعود عليه في اليوم اللي قبل.",
    "Enter a different race": "أدخل سباق ثاني",
    "Event page": "صفحة السباق",
    "Find a race": "دوّر على سباق",
    "Find out when and where to collect your race number.": "اعرف متى ووين تستلم رقم السباق.",
    "Food, water and sleep": "الأكل والموية والنوم",
    "From your recent running, there isn't much time to get ready for this distance. Consider the %@.":
        "على حسب جريك الأخير، الوقت ما يكفي تتجهز زين لهالمسافة. فكّر في %@.",
    "From your recent running, there isn't much time to get ready for this distance. Take it easy and walk when you need to.":
        "على حسب جريك الأخير، الوقت ما يكفي تتجهز زين لهالمسافة. خذها بهدوء وامشِ وقت ما تحتاج.",
    "General tips, not medical advice. Check with a doctor before training if you have a health condition, and stop if something hurts.":
        "هذي نصايح عامة مو استشارة طبية. إذا عندك حالة صحية، راجع الدكتور قبل التمرين، ووقّف إذا حسيت بألم.",
    "Get a week-by-week plan, reminders and a preparation guide.": "لك خطة أسبوع بأسبوع وتذكيرات ودليل تجهيز.",
    "Get good sleep all week, not only the last night.": "نم زين طول الأسبوع، مو بس آخر ليلة.",
    "I've registered": "سجّلت",
    "Lay out your kit and race number, check your start time, and sleep early.": "جهّز ملابسك ورقم السباق، وتأكد من وقت انطلاقك، ونم بدري.",
    "Links open in your browser. RunCheck isn't affiliated with the organiser. Check places, prices, dates and start times on their site.":
        "الروابط تفتح في المتصفح. تطبيق RunCheck ما له علاقة بالجهة المنظمة. تأكد من الأماكن المتوفرة والأسعار والتواريخ وأوقات الانطلاق من موقعهم.",
    "Long run %@": "الجري الطويل %@",
    "Long run day": "يوم الجري الطويل",
    "Long run today": "اليوم جريك الطويل",
    "Long runs": "الجري الطويل",
    "New stage: %@": "مرحلة جديدة: %@",
    "New stages": "المراحل الجديدة",
    "No training plan yet": "ما عندك خطة تمرين للحين",
    "Notifications are off for RunCheck.": "الإشعارات مقفلة لتطبيق RunCheck.",
    "Opens the organiser's site in your browser": "يفتح موقع الجهة المنظمة في المتصفح",
    "Organiser's training guide (PDF)": "دليل التمرين من الجهة المنظمة (PDF بالإنجليزي)",
    "Peak": "الذروة",
    "Pick clothes that don't rub on a long run.": "اختر ملابس ما تحك جلدك في الجري الطويل.",
    "Plus the race": "غير السباق",
    "Practise what you'll eat, drink and wear in the race.": "جرّب اللي بتاكله وتشربه وتلبسه في السباق.",
    "Preparation guide": "دليل التجهيز",
    "Race in shoes you've already run in, not new ones.": "اركض السباق بجزمة سبق وجريت فيها، مو جديدة.",
    "Race morning": "صباح السباق",
    "Race training plan": "خطة تمرين السباق",
    "Race week": "أسبوع السباق",
    "Register": "سجّل",
    "Register with the organiser": "سجّل عند الجهة المنظمة",
    "Registration": "التسجيل",
    "Reminders": "التذكيرات",
    "Rest or go easy the day after.": "ارتح أو خفف في اليوم اللي بعده.",
    "Riyadh": "الرياض",
    "Riyadh Marathon": "ماراثون الرياض",
    "Run less, so you start the race fresh.": "خفف الجري عشان تبدأ السباق وأنت مرتاح.",
    "Run them slowly enough to talk.": "اجرِ بهدوء لدرجة إنك تقدر تسولف.",
    "Run today": "اليوم عليك جري",
    "Running days": "أيام الجري",
    "Runs": "مرات الجري",
    "Runs and jogs both count. If you miss one, carry on with the plan instead of catching up.":
        "الجري والهرولة كلهم ينحسبون. وإذا فاتك واحد، كمّل على الخطة بدون ما تعوّضه.",
    "Set up my race": "جهّز سباقي",
    "Shoes and kit": "الجزمة والملابس",
    "Short, easy runs and plenty of rest.": "جري قصير وخفيف وراحة كثيرة.",
    "Stage %lld of %lld: %@": "المرحلة %lld من %lld: %@",
    "Start slower than you feel like, and enjoy it. Good luck!": "ابدأ أبطأ من اللي بخاطرك، واستمتع. بالتوفيق!",
    "Start slower than you feel like.": "ابدأ أبطأ من اللي بخاطرك.",
    "Taper": "التخفيف",
    "The organiser's minimum age for this distance is %lld.": "أقل عمر لهالمسافة عند الجهة المنظمة هو %lld.",
    "This week's target is %@ in total.": "هدف هالأسبوع %@ بالمجموع.",
    "Training plan": "خطة التمرين",
    "Turn on notifications in Settings": "شغّل الإشعارات من الإعدادات",
    "Turn one on to get a target for each week up to race day.": "شغّل وحدة ويصير لك هدف لكل أسبوع لين يوم السباق.",
    "Your biggest week and longest run.": "أكبر أسبوع لك وأطول جري.",
    "Your distance goes up a little each week.": "مسافتك تزيد شوي كل أسبوع.",
    "Your plan": "خطتك",
    "Your plan has about %@ for this week's long run. Take it easy.": "خطتك فيها حوالي %@ للجري الطويل هالأسبوع. خذها بهدوء.",
    "Your plan starts from your last 4 weeks of running and jogging, and builds up gradually to race day.":
        "خطتك تبدأ من جريك وهرولتك في آخر ٤ أسابيع، وتزيد شوي شوي لين يوم السباق.",
})

PLURALS.update({
    "%lld days to go": {
        "en": {"one": "%lld day to go", "other": "%lld days to go"},
        "ar": {
            "zero": "باقي %lld يوم",
            "one": "باقي يوم واحد",
            "two": "باقي يومين",
            "few": "باقي %lld أيام",
            "many": "باقي %lld يوم",
            "other": "باقي %lld يوم",
        },
    },
})

# Race tab: past races, how the race was moved, and tips
AR.update({
    "Race": "السباق",
    "Your next race, past results and tips": "سباقك الجاي ونتايجك السابقة ونصايح لك",
    "Add your next race": "أضف سباقك الجاي",
    "Count down to it and see the pace your goal needs.": "عد الأيام له، وشوف الإيقاع اللي يحتاجه هدفك.",
    "For your next race": "لسباقك الجاي",
    "Was this a race?": "هل كان هذا سباق؟",
    "Not a race": "مو سباق",
    "Add": "إضافة",
    "Edit": "تعديل",
    "Past races": "السباقات السابقة",
    "Add a past race": "أضف سباق سابق",
    "Edit race": "تعديل السباق",
    "Your race moves here after race day. You can also add races you’ve already run.":
        "سباقك ينتقل هنا بعد يوم السباق. وتقدر تضيف سباقات شاركت فيها من قبل.",
    "No result": "ما فيه نتيجة",
    "Stopped": "توقف",
    "Finish": "النهاية",
    "Time from Apple Health": "الوقت من تطبيق صحة",
    "Official time": "الوقت الرسمي",
    "%@ inside your goal": "أسرع من هدفك بـ %@",
    "%@ over your goal": "أبطأ من هدفك بـ %@",
    "No race found in Health": "ما لقينا سباق في تطبيق صحة",
    "There’s no %@ of running or walking on this day. Check the date and distance, or tap Edit to add your official time.":
        "ما فيه %@ من الجري أو المشي في هذا اليوم. تأكد من التاريخ والمسافة، أو اضغط تعديل وأضف وقتك الرسمي.",
    "Measured": "المسافة المقاسة",
    "How you moved": "كيف تحركت",
    "Work on next": "اشتغل عليها المرة الجاية",
    "Went well": "أشياء ضبطت معك",
    "General guidance from your own numbers, not medical advice.": "إرشادات عامة من أرقامك، وليست نصيحة طبية.",
    "First half": "النصف الأول",
    "Second half": "النصف الثاني",
    "Splits": "المراحل",
    "Your second half was %@ slower": "نصفك الثاني كان أبطأ بـ %@",
    "Your second half was %@ faster": "نصفك الثاني كان أسرع بـ %@",
    "You walked %@ after %@": "مشيت %1$@ بعد %2$@",
    "Stops took %@": "التوقفات أخذت %@",
    "Your tempo fell from %@ to %@": "خطواتك بالدقيقة نزلت من %1$@ إلى %2$@",
    "Your tempo stayed steady at %@": "خطواتك بالدقيقة ثبتت على %@",
    "You met your goal time": "حققت وقتك المستهدف",
    "Even pace from start to finish": "إيقاع ثابت من البداية للنهاية",
    "You hardly stopped at all": "تقريباً ما وقفت أبد",
    "You started at %@. Starting near %@ gives the same finish with an easier second half.":
        "بديت بإيقاع %1$@. لو تبدأ بحدود %2$@ توصل بنفس الوقت ونصفك الثاني أسهل.",
    "Try short, planned walk breaks from the start, and make your long runs a little longer over the weeks.":
        "جرّب فترات مشي قصيرة ومخططة من البداية، وطوّل جريك الطويل شوي شوي مع الأسابيع.",
    "Plan where you’ll stop, and walk through the water stations instead of standing.":
        "خطط وين بتوقف، وامش عند محطات الموية بدل ما توقف.",
    "Shorter, quicker steps help when you’re tired. Practise them at the end of your long runs.":
        "الخطوات القصيرة والسريعة تساعدك وقت التعب. تدرّب عليها في آخر جريك الطويل.",
    "RunCheck finds the race in Apple Health on this day. Add the organiser’s time to use it as your finish time.":
        "يدوّر RunCheck السباق في تطبيق صحة في هذا اليوم. أضف وقت المنظمين عشان نعتمده وقت وصولك.",
    "Remove this race?": "تحذف هذا السباق؟",
    "Your Apple Health data isn’t changed.": "بياناتك في تطبيق صحة ما تتغير.",
})
