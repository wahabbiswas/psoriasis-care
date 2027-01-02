import '../models/public_tip.dart';
import '../utils/bengali_format.dart';

/// Offline curated pack of 36 bilingual (Bengali + English) psoriasis self-care
/// tips rotated deterministically by local calendar date (`YYYY-MM-DD`).
///
/// Guarantees exactly [dailyTipsCount] = 1 automatic daily tip every day,
/// independent of network availability or Firestore admin extra tips.
class DailyTipsPack {
  DailyTipsPack._();

  static const int dailyTipsCount = 1;

  static final DateTime _epoch = DateTime.utc(2026, 1, 1);

  static const List<PublicTip> tips = [
    // ---------- Skin Care / ত্বকের যত্ন (9) ----------
    PublicTip(
      id: 'local-skin-001',
      category: 'ত্বকের যত্ন',
      title: 'গোসলের ৩ মিনিটের মধ্যে ময়েশ্চারাইজার লাগান',
      content:
          'কুসুম গরম পানিতে গোসলের পর তোয়ালে দিয়ে হালকা চেপে শরীর মুছুন এবং ত্বক সামান্য ভেজা থাকতেই সুগন্ধিমুক্ত ঘন ময়েশ্চারাইজার মাখুন। এতে আর্দ্রতা আটকে থাকে এবং শুষ্কতা ও আঁশ ওঠা কমে।',
      titleBn: 'গোসলের ৩ মিনিটের মধ্যে ময়েশ্চারাইজার লাগান',
      bodyBn:
          'কুসুম গরম পানিতে গোসলের পর তোয়ালে দিয়ে হালকা চেপে শরীর মুছুন এবং ত্বক সামান্য ভেজা থাকতেই সুগন্ধিমুক্ত ঘন ময়েশ্চারাইজার মাখুন। এতে আর্দ্রতা আটকে থাকে এবং শুষ্কতা ও আঁশ ওঠা কমে।',
      titleEn: 'Moisturize within 3 minutes after bathing',
      bodyEn:
          'After a lukewarm bath, gently pat your skin dry with a soft towel and apply a fragrance-free thick moisturizer while skin is still slightly damp to lock in moisture and reduce flaking.',
      author: 'সোরিয়াসিস সহায়িকা টিম',
      source: 'auto',
    ),
    PublicTip(
      id: 'local-skin-002',
      category: 'ত্বকের যত্ন',
      title: 'শীতকালে দিনে অন্তত ২–৩ বার ক্রিম ব্যবহার করুন',
      content:
          'শীতের শুষ্ক বাতাসে ত্বক দ্রুত আর্দ্রতা হারায় ও ফাটে। হালকা লোশনের বদলে ঘন ক্রিম বা সুগন্ধিমুক্ত পেট্রোলিয়াম জেলি ব্যবহার করলে কনুই, হাঁটু ও হাতের ত্বক নরম থাকে।',
      titleBn: 'শীতকালে দিনে অন্তত ২–৩ বার ক্রিম ব্যবহার করুন',
      bodyBn:
          'শীতের শুষ্ক বাতাসে ত্বক দ্রুত আর্দ্রতা হারায় ও ফাটে। হালকা লোশনের বদলে ঘন ক্রিম বা সুগন্ধিমুক্ত পেট্রোলিয়াম জেলি ব্যবহার করলে কনুই, হাঁটু ও হাতের ত্বক নরম থাকে।',
      titleEn: 'Apply thick cream 2–3 times daily in winter',
      bodyEn:
          'Dry winter air strips moisture quickly. Choose rich creams or fragrance-free petroleum jelly over thin lotions to keep elbows, knees, and hands soft and protected.',
      author: 'সোরিয়াসিস সহায়িকা টিম',
      source: 'auto',
    ),
    PublicTip(
      id: 'local-skin-003',
      category: 'ত্বকের যত্ন',
      title: 'অতিরিক্ত গরম পানিতে গোসল এড়িয়ে চলুন',
      content:
          'খুব গরম পানি ত্বকের প্রাকৃতিক তেল ধুয়ে ফেলে শুষ্কতা ও চুলকানি বাড়ায়। সবসময় স্বাভাবিক বা হালকা কুসুম গরম পানিতে ৫–১০ মিনিটের মধ্যে গোসল শেষ করুন।',
      titleBn: 'অতিরিক্ত গরম পানিতে গোসল এড়িয়ে চলুন',
      bodyBn:
          'খুব গরম পানি ত্বকের প্রাকৃতিক তেল ধুয়ে ফেলে শুষ্কতা ও চুলকানি বাড়ায়। সবসময় স্বাভাবিক বা হালকা কুসুম গরম পানিতে ৫–১০ মিনিটের মধ্যে গোসল শেষ করুন।',
      titleEn: 'Avoid very hot showers or baths',
      bodyEn:
          'Hot water washes away natural skin oils and worsens dryness and itching. Keep baths short (5–10 minutes) using lukewarm or room-temperature water.',
      author: 'সোরিয়াসিস সহায়িকা টিম',
      source: 'auto',
    ),
    PublicTip(
      id: 'local-skin-004',
      category: 'ত্বকের যত্ন',
      title: 'নখ দিয়ে আঁশ তোলা বা জোরে ঘষা এড়িয়ে চলুন',
      content:
          'চুলকানি হলেও নখ দিয়ে আঁশ তুলবেন না—এতে ত্বকে ক্ষত ও সংক্রমণ হতে পারে এবং নতুন জায়গায় দাগ ছড়িয়ে পড়তে পারে। ঠান্ডা ভেজা কাপড়ের হালকা সেঁক বা ময়েশ্চারাইজার ব্যবহার করুন।',
      titleBn: 'নখ দিয়ে আঁশ তোলা বা জোরে ঘষা এড়িয়ে চলুন',
      bodyBn:
          'চুলকানি হলেও নখ দিয়ে আঁশ তুলবেন না—এতে ত্বকে ক্ষত ও সংক্রমণ হতে পারে এবং নতুন জায়গায় দাগ ছড়িয়ে পড়তে পারে। ঠান্ডা ভেজা কাপড়ের হালকা সেঁক বা ময়েশ্চারাইজার ব্যবহার করুন।',
      titleEn: 'Avoid picking scales or scratching',
      bodyEn:
          'Picking plaques can break the skin, risk infection, and trigger new patches. Soothe itch with a cool damp compress or a fresh layer of moisturizer instead.',
      author: 'সোরিয়াসিস সহায়িকা টিম',
      source: 'auto',
    ),
    PublicTip(
      id: 'local-skin-005',
      category: 'ত্বকের যত্ন',
      title: 'মাথার ত্বকের যত্নে ধৈর্য ধরুন',
      content:
          'মাথার ত্বকে আঁশ থাকলে ধারালো চিরুনি বা নখ দিয়ে জোর করে তুলবেন না। চিকিৎসকের নির্দেশিত শ্যাম্পু হালকাভাবে লাগিয়ে কয়েক মিনিট রেখে ধুয়ে ফেলুন।',
      titleBn: 'মাথার ত্বকের যত্নে ধৈর্য ধরুন',
      bodyBn:
          'মাথার ত্বকে আঁশ থাকলে ধারালো চিরুনি বা নখ দিয়ে জোর করে তুলবেন না। চিকিৎসকের নির্দেশিত শ্যাম্পু হালকাভাবে লাগিয়ে কয়েক মিনিট রেখে ধুয়ে ফেলুন।',
      titleEn: 'Be gentle with scalp care',
      bodyEn:
          'Do not scrape scalp scales with sharp combs or fingernails. Gently massage your doctor-recommended shampoo, let it sit for a few minutes, and rinse thoroughly.',
      author: 'সোরিয়াসিস সহায়িকা টিম',
      source: 'auto',
    ),
    PublicTip(
      id: 'local-skin-006',
      category: 'ত্বকের যত্ন',
      title: 'হাত ধোয়ার পরপরই ক্রিম লাগান',
      content:
          'বারবার সাবান বা ডিটারজেন্টে হাত ধুলে আঙুল ও হাতের তালু শুষ্ক হয়ে ফাটতে পারে। বাসন ধোয়া বা কাপড় কাচার সময় গ্লাভস পরুন এবং প্রতিবার হাত ধুয়ে ময়েশ্চারাইজার দিন।',
      titleBn: 'হাত ধোয়ার পরপরই ক্রিম লাগান',
      bodyBn:
          'বারবার সাবান বা ডিটারজেন্টে হাত ধুলে আঙুল ও হাতের তালু শুষ্ক হয়ে ফাটতে পারে। বাসন ধোয়া বা কাপড় কাচার সময় গ্লাভস পরুন এবং প্রতিবার হাত ধুয়ে ময়েশ্চারাইজার দিন।',
      titleEn: 'Moisturize hands after every wash',
      bodyEn:
          'Frequent washing with harsh soaps can dry and crack hands. Wear gloves when washing dishes or laundry, and apply hand cream immediately after drying.',
      author: 'সোরিয়াসিস সহায়িকা টিম',
      source: 'auto',
    ),
    PublicTip(
      id: 'local-skin-007',
      category: 'ত্বকের যত্ন',
      title: 'নখ ছোট ও পরিষ্কার রাখুন',
      content:
          'নখ ছোট রাখলে ঘুমের মধ্যে অনিচ্ছাকৃতভাবে চুলকালেও ত্বক ছিঁড়ে যাওয়ার ঝুঁকি কমে। নখের নিচে আঁশ জমলে আলতোভাবে পরিষ্কার করে নিন।',
      titleBn: 'নখ ছোট ও পরিষ্কার রাখুন',
      bodyBn:
          'নখ ছোট রাখলে ঘুমের মধ্যে অনিচ্ছাকৃতভাবে চুলকালেও ত্বক ছিঁড়ে যাওয়ার ঝুঁকি কমে। নখের নিচে আঁশ জমলে আলতোভাবে পরিষ্কার করে নিন।',
      titleEn: 'Keep fingernails trimmed and smooth',
      bodyEn:
          'Short, smooth nails lower the risk of scratching and breaking skin while asleep. Clean gently beneath nails without digging aggressively.',
      author: 'সোরিয়াসিস সহায়িকা টিম',
      source: 'auto',
    ),
    PublicTip(
      id: 'local-skin-008',
      category: 'ত্বকের যত্ন',
      title: 'সুতির ঢিলেঢালা পোশাক বেছে নিন',
      content:
          'আঁটসাঁট বা সিন্থেটিক কাপড়ে ত্বকে ঘর্ষণ ও ঘাম জমে জ্বালাপোড়া বাড়াতে পারে। নরম, বাতাস চলাচলযোগ্য সুতির ঢিলেঢালা পোশাক পরলে ত্বক আরামে থাকে।',
      titleBn: 'সুতির ঢিলেঢালা পোশাক বেছে নিন',
      bodyBn:
          'আঁটসাঁট বা সিন্থেটিক কাপড়ে ত্বকে ঘর্ষণ ও ঘাম জমে জ্বালাপোড়া বাড়াতে পারে। নরম, বাতাস চলাচলযোগ্য সুতির ঢিলেঢালা পোশাক পরলে ত্বক আরামে থাকে।',
      titleEn: 'Choose loose, breathable cotton clothing',
      bodyEn:
          'Tight or synthetic fabrics can trap sweat and irritate sensitive plaques. Soft, loose cotton clothes reduce friction and help keep skin comfortable.',
      author: 'সোরিয়াসিস সহায়িকা টিম',
      source: 'auto',
    ),
    PublicTip(
      id: 'local-skin-009',
      category: 'ত্বকের যত্ন',
      title: 'ঘাম জমে থাকলে দ্রুত শুকিয়ে নিন',
      content:
          'গরম ও আর্দ্র আবহাওয়ায় ভাঁজযুক্ত স্থানে ঘাম জমলে অস্বস্তি ও চুলকানি বাড়তে পারে। হালকা সুতি রুমাল বা নরম তোয়ালে দিয়ে ঘাম চেপে মুছে শুষ্ক রাখুন।',
      titleBn: 'ঘাম জমে থাকলে দ্রুত শুকিয়ে নিন',
      bodyBn:
          'গরম ও আর্দ্র আবহাওয়ায় ভাঁজযুক্ত স্থানে ঘাম জমলে অস্বস্তি ও চুলকানি বাড়তে পারে। হালকা সুতি রুমাল বা নরম তোয়ালে দিয়ে ঘাম চেপে মুছে শুষ্ক রাখুন।',
      titleEn: 'Pat sweat dry promptly in humid weather',
      bodyEn:
          'Sweat trapped in skin folds can sting and worsen irritation during warm, humid days. Gently blot skin folds dry with a clean cotton towel.',
      author: 'সোরিয়াসিস সহায়িকা টিম',
      source: 'auto',
    ),

    // ---------- Food / Triggers / খাবার/ট্রিগার (9) ----------
    PublicTip(
      id: 'local-food-001',
      category: 'খাবার/ট্রিগার',
      title: 'নিজের খাবারের ট্রিগার শনাক্ত করতে ডায়েরি লিখুন',
      content:
          'সবার ক্ষেত্রে একই খাবার সমস্যা বাড়ায় না। কোন খাবার খাওয়ার ২৪–৪৮ ঘণ্টার মধ্যে চুলকানি বা লালচে ভাব বাড়ে তা নিয়মিত ট্রিগার ডায়েরিতে নোট রাখুন।',
      titleBn: 'নিজের খাবারের ট্রিগার শনাক্ত করতে ডায়েরি লিখুন',
      bodyBn:
          'সবার ক্ষেত্রে একই খাবার সমস্যা বাড়ায় না। কোন খাবার খাওয়ার ২৪–৪৮ ঘণ্টার মধ্যে চুলকানি বা লালচে ভাব বাড়ে তা নিয়মিত ট্রিগার ডায়েরিতে নোট রাখুন।',
      titleEn: 'Log food triggers in your diary',
      bodyEn:
          'Triggers vary from person to person. Note any meals followed within 24–48 hours by extra itching or redness in your Trigger Diary before cutting foods unnecessarily.',
      author: 'সোরিয়াসিস সহায়িকা টিম',
      source: 'auto',
    ),
    PublicTip(
      id: 'local-food-002',
      category: 'খাবার/ট্রিগার',
      title: 'পর্যাপ্ত পানি পান করে শরীর আর্দ্র রাখুন',
      content:
          'প্রতিদিন পর্যাপ্ত বিশুদ্ধ পানি পান করলে ত্বক ভেতর থেকে আর্দ্রতা বজায় রাখতে সাহায্য করে। পাশে পানির বোতল রাখলে নিয়মিত পানি পান করা সহজ হয়।',
      titleBn: 'পর্যাপ্ত পানি পান করে শরীর আর্দ্র রাখুন',
      bodyBn:
          'প্রতিদিন পর্যাপ্ত বিশুদ্ধ পানি পান করলে ত্বক ভেতর থেকে আর্দ্রতা বজায় রাখতে সাহায্য করে। পাশে পানির বোতল রাখলে নিয়মিত পানি পান করা সহজ হয়।',
      titleEn: 'Stay hydrated throughout the day',
      bodyEn:
          'Drinking enough clean water daily supports overall skin hydration and comfort. Keeping a water bottle nearby makes sipping easier.',
      author: 'সোরিয়াসিস সহায়িকা টিম',
      source: 'auto',
    ),
    PublicTip(
      id: 'local-food-003',
      category: 'খাবার/ট্রিগার',
      title: 'ওমেগা-৩ সমৃদ্ধ দেশীয় মাছ খাদ্যতালিকায় রাখুন',
      content:
          'সুষম খাবারের অংশ হিসেবে শাকসবজি, ডাল ও ওমেগা-৩ সমৃদ্ধ মাছ (যেমন ইলিশ, রুই বা সামুদ্রিক মাছ) শরীরের প্রদাহ কমাতে সহায়ক হতে পারে।',
      titleBn: 'ওমেগা-৩ সমৃদ্ধ দেশীয় মাছ খাদ্যতালিকায় রাখুন',
      bodyBn:
          'সুষম খাবারের অংশ হিসেবে শাকসবজি, ডাল ও ওমেগা-৩ সমৃদ্ধ মাছ (যেমন ইলিশ, রুই বা সামুদ্রিক মাছ) শরীরের প্রদাহ কমাতে সহায়ক হতে পারে।',
      titleEn: 'Include omega-3 rich fish in balanced meals',
      bodyEn:
          'Alongside vegetables and lentils, omega-3 rich fish (such as hilsa, mackerel, or sardines) can support a balanced, skin-friendly diet.',
      author: 'সোরিয়াসিস সহায়িকা টিম',
      source: 'auto',
    ),
    PublicTip(
      id: 'local-food-004',
      category: 'খাবার/ট্রিগার',
      title: 'ধূমপান ও তামাকজাত দ্রব্য এড়িয়ে চলুন',
      content:
          'ধূমপান, জর্দা বা গুল সোরিয়াসিসের প্রদাহ বাড়াতে ও ওষুধের কার্যকারিতা কমাতে পারে। ধীরে ধীরে এগুলো কমিয়ে আনা ত্বক ও সামগ্রিক স্বাস্থ্যের জন্য উপকারী।',
      titleBn: 'ধূমপান ও তামাকজাত দ্রব্য এড়িয়ে চলুন',
      bodyBn:
          'ধূমপান, জর্দা বা গুল সোরিয়াসিসের প্রদাহ বাড়াতে ও ওষুধের কার্যকারিতা কমাতে পারে। ধীরে ধীরে এগুলো কমিয়ে আনা ত্বক ও সামগ্রিক স্বাস্থ্যের জন্য উপকারী।',
      titleEn: 'Avoid smoking and tobacco products',
      bodyEn:
          'Smoking and smokeless tobacco can fuel inflammation and reduce how well treatments work. Cutting back benefits both your skin and overall health.',
      author: 'সোরিয়াসিস সহায়িকা টিম',
      source: 'auto',
    ),
    PublicTip(
      id: 'local-food-005',
      category: 'খাবার/ট্রিগার',
      title: 'অতিরিক্ত চিনি ও প্রক্রিয়াজাত খাবার কমান',
      content:
          'কোমল পানীয়, অতিরিক্ত মিষ্টি ও প্যাকেটজাত খাবার শরীরে প্রদাহ বাড়াতে পারে। এর বদলে তাজা ফল, শসা, গাজর, ডাবের পানি বা বাদাম বেছে নিতে পারেন।',
      titleBn: 'অতিরিক্ত চিনি ও প্রক্রিয়াজাত খাবার কমান',
      bodyBn:
          'কোমল পানীয়, অতিরিক্ত মিষ্টি ও প্যাকেটজাত খাবার শরীরে প্রদাহ বাড়াতে পারে। এর বদলে তাজা ফল, শসা, গাজর, ডাবের পানি বা বাদাম বেছে নিতে পারেন।',
      titleEn: 'Limit added sugar and ultra-processed snacks',
      bodyEn:
          'Sugary drinks and heavily processed snacks may contribute to flares. Swap in fresh fruit, cucumber, carrots, coconut water, or unsalted nuts.',
      author: 'সোরিয়াসিস সহায়িকা টিম',
      source: 'auto',
    ),
    PublicTip(
      id: 'local-food-006',
      category: 'খাবার/ট্রিগার',
      title: 'রঙিন শাকসবজি ও মৌসুমি ফল খান',
      content:
          'পালং শাক, লাল শাক, ব্রোকলি, পেয়ারা, পেঁপে ও আমলকির মতো খাবার অ্যান্টিঅক্সিডেন্টে সমৃদ্ধ, যা শরীরের স্বাভাবিক রোগ প্রতিরোধ ব্যবস্থা সুস্থ রাখতে সাহায্য করে।',
      titleBn: 'রঙিন শাকসবজি ও মৌসুমি ফল খান',
      bodyBn:
          'পালং শাক, লাল শাক, ব্রোকলি, পেয়ারা, পেঁপে ও আমলকির মতো খাবার অ্যান্টিঅক্সিডেন্টে সমৃদ্ধ, যা শরীরের স্বাভাবিক রোগ প্রতিরোধ ব্যবস্থা সুস্থ রাখতে সাহায্য করে।',
      titleEn: 'Eat colorful greens and seasonal fruits',
      bodyEn:
          'Foods like spinach, red amaranth, broccoli, guava, papaya, and amla provide antioxidants that help support healthy immune balance.',
      author: 'সোরিয়াসিস সহায়িকা টিম',
      source: 'auto',
    ),
    PublicTip(
      id: 'local-food-007',
      category: 'খাবার/ট্রিগার',
      title: 'এসি-র শুষ্ক পরিবেশে পানি ও ক্রিম রাখুন',
      content:
          'দীর্ঘ সময় এসি রুমে থাকলে ত্বক ও শরীর দ্রুত শুষ্ক হয়ে যায়। পাশে পানির বোতল রাখুন এবং হাত-পায়ে হালকা সুগন্ধিমুক্ত ময়েশ্চারাইজার ব্যবহার করুন।',
      titleBn: 'এসি-র শুষ্ক পরিবেশে পানি ও ক্রিম রাখুন',
      bodyBn:
          'দীর্ঘ সময় এসি রুমে থাকলে ত্বক ও শরীর দ্রুত শুষ্ক হয়ে যায়। পাশে পানির বোতল রাখুন এবং হাত-পায়ে হালকা সুগন্ধিমুক্ত ময়েশ্চারাইজার ব্যবহার করুন।',
      titleEn: 'Counter dry air-conditioned rooms',
      bodyEn:
          'Long hours in AC rooms dry out both air and skin. Keep water handy and reapply a fragrance-free moisturizer on exposed hands and arms.',
      author: 'সোরিয়াসিস সহায়িকা টিম',
      source: 'auto',
    ),
    PublicTip(
      id: 'local-food-008',
      category: 'খাবার/ট্রিগার',
      title: 'নিয়মিত হালকা হাঁটাচলা বা স্ট্রেচিং করুন',
      content:
          'প্রতিদিন ২০–৩০ মিনিট হালকা হাঁটা বা স্ট্রেচিং শরীরের প্রদাহ কমাতে ও মেজাজ ভালো রাখতে সহায়তা করে। হাঁটার পর ঘাম শুকিয়ে হালকা গোসল করে নিন।',
      titleBn: 'নিয়মিত হালকা হাঁটাচলা বা স্ট্রেচিং করুন',
      bodyBn:
          'প্রতিদিন ২০–৩০ মিনিট হালকা হাঁটা বা স্ট্রেচিং শরীরের প্রদাহ কমাতে ও মেজাজ ভালো রাখতে সহায়তা করে। হাঁটার পর ঘাম শুকিয়ে হালকা গোসল করে নিন।',
      titleEn: 'Stay active with gentle daily walks',
      bodyEn:
          '20–30 minutes of light walking or stretching helps support healthy weight, mood, and joint mobility. Rinse sweat off afterward and moisturize.',
      author: 'সোরিয়াসিস সহায়িকা টিম',
      source: 'auto',
    ),
    PublicTip(
      id: 'local-food-009',
      category: 'খাবার/ট্রিগার',
      title: 'অহেতুক একসাথে অনেক খাবার বাদ দেবেন না',
      content:
          'অন্যের কথায় একসাথে অনেক খাবার বন্ধ করলে পুষ্টির ঘাটতি হতে পারে। কোনো খাবার ট্রিগার মনে হলে নোট রেখে চিকিৎসক বা পুষ্টিবিদের পরামর্শ নিন।',
      titleBn: 'অহেতুক একসাথে অনেক খাবার বাদ দেবেন না',
      bodyBn:
          'অন্যের কথায় একসাথে অনেক খাবার বন্ধ করলে পুষ্টির ঘাটতি হতে পারে। কোনো খাবার ট্রিগার মনে হলে নোট রেখে চিকিৎসক বা পুষ্টিবিদের পরামর্শ নিন।',
      titleEn: 'Avoid extreme elimination diets without guidance',
      bodyEn:
          'Cutting out too many foods at once can cause nutritional gaps. Track suspected triggers first and discuss dietary changes with a doctor or dietitian.',
      author: 'সোরিয়াসিস সহায়িকা টিম',
      source: 'auto',
    ),

    // ---------- Sleep & Stress / ঘুম ও চাপ (9) ----------
    PublicTip(
      id: 'local-sleep-001',
      category: 'ঘুম ও চাপ',
      title: 'প্রতিদিন ৭–৮ ঘণ্টা নিয়মিত ঘুমের রুটিন রাখুন',
      content:
          'প্রতিদিন একই সময়ে ঘুমাতে যাওয়া এবং ৭–৮ ঘণ্টা নিরবচ্ছিন্ন ঘুম ত্বকের স্বাভাবিক পুনরুদ্ধারে সাহায্য করে। চুলকানির জন্য ঘুম ভাঙলে ঘুমানোর আগে ময়েশ্চারাইজার লাগিয়ে নিন।',
      titleBn: 'প্রতিদিন ৭–৮ ঘণ্টা নিয়মিত ঘুমের রুটিন রাখুন',
      bodyBn:
          'প্রতিদিন একই সময়ে ঘুমাতে যাওয়া এবং ৭–৮ ঘণ্টা নিরবচ্ছিন্ন ঘুম ত্বকের স্বাভাবিক পুনরুদ্ধারে সাহায্য করে। চুলকানির জন্য ঘুম ভাঙলে ঘুমানোর আগে ময়েশ্চারাইজার লাগিয়ে নিন।',
      titleEn: 'Stick to a steady 7–8 hour sleep schedule',
      bodyEn:
          'Going to bed at the same time each night supports skin recovery. If itching wakes you up, apply moisturizer right before sleep.',
      author: 'সোরিয়াসিস সহায়িকা টিম',
      source: 'auto',
    ),
    PublicTip(
      id: 'local-sleep-002',
      category: 'ঘুম ও চাপ',
      title: 'মানসিক চাপ কমাতে ৪-৪-৪ শ্বাস-প্রশ্বাস অনুশীলন',
      content:
          'হঠাৎ দুশ্চিন্তা বা চুলকানির অস্বস্তি বাড়লে ৪ সেকেন্ড ধরে নাক দিয়ে শ্বাস নিন, ৪ সেকেন্ড ধরে রাখুন এবং ৪ সেকেন্ড ধরে ধীরে ছাড়ুন—এটি কয়েকবার করলে মন শান্ত হয়।',
      titleBn: 'মানসিক চাপ কমাতে ৪-৪-৪ শ্বাস-প্রশ্বাস অনুশীলন',
      bodyBn:
          'হঠাৎ দুশ্চিন্তা বা চুলকানির অস্বস্তি বাড়লে ৪ সেকেন্ড ধরে নাক দিয়ে শ্বাস নিন, ৪ সেকেন্ড ধরে রাখুন এবং ৪ সেকেন্ড ধরে ধীরে ছাড়ুন—এটি কয়েকবার করলে মন শান্ত হয়।',
      titleEn: 'Try 4-4-4 breathing during stressful moments',
      bodyEn:
          'When stress or itch spikes, inhale gently for 4 seconds, hold for 4 seconds, and exhale slowly for 4 seconds. Repeat a few times to calm your mind.',
      author: 'সোরিয়াসিস সহায়িকা টিম',
      source: 'auto',
    ),
    PublicTip(
      id: 'local-sleep-003',
      category: 'ঘুম ও চাপ',
      title: 'ঘুমানোর আগে ১০ মিনিট পর্দা থেকে দূরে থাকুন',
      content:
          'রাতে ঘুমানোর আগে মোবাইল বা টিভির পর্দা এড়িয়ে চললে মস্তিষ্ক শান্ত হয় এবং ঘুম গভীর হয়। গভীর ঘুম মানসিক চাপ ও চুলকানি সহ্য করার ক্ষমতা বাড়ায়।',
      titleBn: 'ঘুমানোর আগে ১০ মিনিট পর্দা থেকে দূরে থাকুন',
      bodyBn:
          'রাতে ঘুমানোর আগে মোবাইল বা টিভির পর্দা এড়িয়ে চললে মস্তিষ্ক শান্ত হয় এবং ঘুম গভীর হয়। গভীর ঘুম মানসিক চাপ ও চুলকানি সহ্য করার ক্ষমতা বাড়ায়।',
      titleEn: 'Unplug from screens before bedtime',
      bodyEn:
          'Stepping away from phone or TV screens for 10–20 minutes before bed helps you fall asleep faster and enjoy deeper, more restorative rest.',
      author: 'সোরিয়াসিস সহায়িকা টিম',
      source: 'auto',
    ),
    PublicTip(
      id: 'local-sleep-004',
      category: 'ঘুম ও চাপ',
      title: 'নরম সুতির বিছানার চাদর ব্যবহার করুন',
      content:
          'খসখসে বা সিন্থেটিক চাদর রাতে ত্বকে ঘর্ষণ সৃষ্টি করতে পারে। নিয়মিত ধোয়া নরম সুতির চাদর ও বালিশের কভার ব্যবহার করলে আরামদায়ক ঘুম হয়।',
      titleBn: 'নরম সুতির বিছানার চাদর ব্যবহার করুন',
      bodyBn:
          'খসখসে বা সিন্থেটিক চাদর রাতে ত্বকে ঘর্ষণ সৃষ্টি করতে পারে। নিয়মিত ধোয়া নরম সুতির চাদর ও বালিশের কভার ব্যবহার করলে আরামদায়ক ঘুম হয়।',
      titleEn: 'Sleep on clean, soft cotton sheets',
      bodyEn:
          'Rough or synthetic bedding can rub sensitive skin overnight. Freshly washed soft cotton sheets and pillowcases help reduce friction and itch.',
      author: 'সোরিয়াসিস সহায়িকা টিম',
      source: 'auto',
    ),
    PublicTip(
      id: 'local-sleep-005',
      category: 'ঘুম ও চাপ',
      title: 'নিজের সাথে সহমর্মী থাকুন',
      content:
          'সোরিয়াসিস কখনোই আপনার পরিষ্কার-পরিচ্ছন্নতার অভাব বা ব্যক্তিগত ভুলের কারণে হয় না। মন খারাপ হলে পরিবার, বন্ধু বা চিকিৎসকের সাথে খোলাখুলি কথা বলুন।',
      titleBn: 'নিজের সাথে সহমর্মী থাকুন',
      bodyBn:
          'সোরিয়াসিস কখনোই আপনার পরিষ্কার-পরিচ্ছন্নতার অভাব বা ব্যক্তিগত ভুলের কারণে হয় না। মন খারাপ হলে পরিবার, বন্ধু বা চিকিৎসকের সাথে খোলাখুলি কথা বলুন।',
      titleEn: 'Be kind to yourself on flare days',
      bodyEn:
          'Psoriasis is not caused by poor hygiene or personal fault. If flare-ups weigh on your mood, talk openly with family, friends, or your doctor.',
      author: 'সোরিয়াসিস সহায়িকা টিম',
      source: 'auto',
    ),
    PublicTip(
      id: 'local-sleep-006',
      category: 'ঘুম ও চাপ',
      title: 'ঘুম ও লক্ষণের সম্পর্ক ট্র্যাক করুন',
      content:
          'কোন রাতে ঘুম কম হলে পরের দিন চুলকানি বা লালচে ভাব বাড়ে কি না, তা দৈনিক লক্ষণ ট্র্যাকারে লিখলে সহজেই সম্পর্কটা বুঝতে পারবেন।',
      titleBn: 'ঘুম ও লক্ষণের সম্পর্ক ট্র্যাক করুন',
      bodyBn:
          'কোন রাতে ঘুম কম হলে পরের দিন চুলকানি বা লালচে ভাব বাড়ে কি না, তা দৈনিক লক্ষণ ট্র্যাকারে লিখলে সহজেই সম্পর্কটা বুঝতে পারবেন।',
      titleEn: 'Track how sleep affects next-day symptoms',
      bodyEn:
          'Logging sleep quality alongside itch and redness in your Symptom Tracker helps reveal whether restless nights precede flare-ups.',
      author: 'সোরিয়াসিস সহায়িকা টিম',
      source: 'auto',
    ),
    PublicTip(
      id: 'local-sleep-007',
      category: 'ঘুম ও চাপ',
      title: 'বিকেল বা সন্ধ্যার পর চা/কফি কমান',
      content:
          'সন্ধ্যার পর বেশি ক্যাফেইন পান করলে ঘুম পাতলা হয়ে যেতে পারে। রাতে ভালো ঘুমের জন্য দুপুরের পর চা বা কফি সীমিত রাখুন।',
      titleBn: 'বিকেল বা সন্ধ্যার পর চা/কফি কমান',
      bodyBn:
          'সন্ধ্যার পর বেশি ক্যাফেইন পান করলে ঘুম পাতলা হয়ে যেতে পারে। রাতে ভালো ঘুমের জন্য দুপুরের পর চা বা কফি সীমিত রাখুন।',
      titleEn: 'Cut back on evening tea or coffee',
      bodyEn:
          'Caffeine late in the day can lighten sleep quality. Try limiting tea or coffee after mid-afternoon to rest more deeply at night.',
      author: 'সোরিয়াসিস সহায়িকা টিম',
      source: 'auto',
    ),
    PublicTip(
      id: 'local-sleep-008',
      category: 'ঘুম ও চাপ',
      title: 'প্রতিদিন ১০ মিনিট শান্ত কাজে সময় দিন',
      content:
          'অতিরিক্ত দুশ্চিন্তা অনেক সময় ফ্লেয়ার-আপ বাড়িয়ে দিতে পারে। প্রতিদিন ১০–১৫ মিনিট ধীরে হাঁটা, প্রার্থনা, ধ্যান বা পছন্দের শান্ত কাজে সময় দিন।',
      titleBn: 'প্রতিদিন ১০ মিনিট শান্ত কাজে সময় দিন',
      bodyBn:
          'অতিরিক্ত দুশ্চিন্তা অনেক সময় ফ্লেয়ার-আপ বাড়িয়ে দিতে পারে। প্রতিদিন ১০–১৫ মিনিট ধীরে হাঁটা, প্রার্থনা, ধ্যান বা পছন্দের শান্ত কাজে সময় দিন।',
      titleEn: 'Take 10 calm minutes for yourself daily',
      bodyEn:
          'High stress can aggravate flares. Set aside 10–15 minutes daily for prayer, meditation, gentle breathing, or a quiet hobby you enjoy.',
      author: 'সোরিয়াসিস সহায়িকা টিম',
      source: 'auto',
    ),
    PublicTip(
      id: 'local-sleep-009',
      category: 'ঘুম ও চাপ',
      title: 'মৃদু ডিটারজেন্টে বিছানা ও কাপড় ধুয়ে নিন',
      content:
          'বেশি সুগন্ধি ডিটারজেন্টের অবশিষ্টাংশ কাপড়ে লেগে থেকে রাতে চুলকানি বাড়াতে পারে। মৃদু ডিটারজেন্ট ব্যবহার করে অতিরিক্ত পানি দিয়ে ধুয়ে শুকিয়ে নিন।',
      titleBn: 'মৃদু ডিটারজেন্টে বিছানা ও কাপড় ধুয়ে নিন',
      bodyBn:
          'বেশি সুগন্ধি ডিটারজেন্টের অবশিষ্টাংশ কাপড়ে লেগে থেকে রাতে চুলকানি বাড়াতে পারে। মৃদু ডিটারজেন্ট ব্যবহার করে অতিরিক্ত পানি দিয়ে ধুয়ে শুকিয়ে নিন।',
      titleEn: 'Rinse laundry well with mild detergent',
      bodyEn:
          'Residual fragrance from strong laundry soaps can irritate skin while you sleep. Use a gentle detergent and rinse clothes and bedding thoroughly.',
      author: 'সোরিয়াসিস সহায়িকা টিম',
      source: 'auto',
    ),

    // ---------- Doctor Advice / ডাক্তারের পরামর্শ (9) ----------
    PublicTip(
      id: 'local-doc-001',
      category: 'ডাক্তারের পরামর্শ',
      title: 'ভিজিটে লক্ষণের পিডিএফ রিপোর্ট ও ছবি সাথে রাখুন',
      content:
          'চেকআপে যাওয়ার আগে অ্যাপ থেকে পিডিএফ রিপোর্ট ও অগ্রগতির ছবি গুছিয়ে নিলে চর্মরোগ বিশেষজ্ঞ দ্রুত বুঝতে পারবেন কোন ওষুধ বা অভ্যাসে উন্নতি হচ্ছে।',
      titleBn: 'ভিজিটে লক্ষণের পিডিএফ রিপোর্ট ও ছবি সাথে রাখুন',
      bodyBn:
          'চেকআপে যাওয়ার আগে অ্যাপ থেকে পিডিএফ রিপোর্ট ও অগ্রগতির ছবি গুছিয়ে নিলে চর্মরোগ বিশেষজ্ঞ দ্রুত বুঝতে পারবেন কোন ওষুধ বা অভ্যাসে উন্নতি হচ্ছে।',
      titleEn: 'Bring your PDF report and progress photos to visits',
      bodyEn:
          'Sharing your exported symptom PDF and dated progress photos helps your dermatologist quickly spot what is improving and adjust care accurately.',
      author: 'সোরিয়াসিস সহায়িকা টিম',
      source: 'auto',
    ),
    PublicTip(
      id: 'local-doc-002',
      category: 'ডাক্তারের পরামর্শ',
      title: 'পরামর্শ ছাড়া ওষুধ হঠাৎ বন্ধ বা পরিবর্তন করবেন না',
      content:
          'ত্বক কিছুটা ভালো মনে হলেও চিকিৎসকের পরামর্শ ছাড়া নির্ধারিত মলম বা স্টেরয়েড ওষুধ হঠাৎ বন্ধ করলে উপসর্গ আরও তীব্রভাবে ফিরে আসতে পারে।',
      titleBn: 'পরামর্শ ছাড়া ওষুধ হঠাৎ বন্ধ বা পরিবর্তন করবেন না',
      bodyBn:
          'ত্বক কিছুটা ভালো মনে হলেও চিকিৎসকের পরামর্শ ছাড়া নির্ধারিত মলম বা স্টেরয়েড ওষুধ হঠাৎ বন্ধ করলে উপসর্গ আরও তীব্রভাবে ফিরে আসতে পারে।',
      titleEn: 'Never stop prescribed medicine abruptly',
      bodyEn:
          'Even when skin looks clearer, stopping prescribed ointments or steroids suddenly can cause a severe rebound flare. Always consult your doctor first.',
      author: 'সোরিয়াসিস সহায়িকা টিম',
      source: 'auto',
    ),
    PublicTip(
      id: 'local-doc-003',
      category: 'ডাক্তারের পরামর্শ',
      title: 'অজানা কবিরাজি বা লেবেলহীন মলম এড়িয়ে চলুন',
      content:
          'দ্রুত ফলাফলের আশায় অজানা বা অনিয়ন্ত্রিত স্টেরয়েড মলম ব্যবহার করলে ত্বক পাতলা হয়ে যেতে পারে এবং পরবর্তীতে রোগ মারাত্মকভাবে ফিরে আসতে পারে।',
      titleBn: 'অজানা কবিরাজি বা লেবেলহীন মলম এড়িয়ে চলুন',
      bodyBn:
          'দ্রুত ফলাফলের আশায় অজানা বা অনিয়ন্ত্রিত স্টেরয়েড মলম ব্যবহার করলে ত্বক পাতলা হয়ে যেতে পারে এবং পরবর্তীতে রোগ মারাত্মকভাবে ফিরে আসতে পারে।',
      titleEn: 'Avoid unlabeled creams or unregulated remedies',
      bodyEn:
          'Unverified mixtures or hidden strong steroids can thin the skin and trigger worsening flares later. Stick to medicines prescribed by a qualified doctor.',
      author: 'সোরিয়াসিস সহায়িকা টিম',
      source: 'auto',
    ),
    PublicTip(
      id: 'local-doc-004',
      category: 'ডাক্তারের পরামর্শ',
      title: 'গিঁটে ব্যথা বা সকালে জড়তা হলে চিকিৎসককে জানান',
      content:
          'হাত, পা, আঙুল বা কোমরের গিঁটে ব্যথা, ফোলাভাব বা সকালে ঘুম থেকে উঠলে জড়তা সোরিয়াটিক আর্থ্রাইটিসের লক্ষণ হতে পারে—দ্রুত পরীক্ষা করানো জরুরি।',
      titleBn: 'গিঁটে ব্যথা বা সকালে জড়তা হলে চিকিৎসককে জানান',
      bodyBn:
          'হাত, পা, আঙুল বা কোমরের গিঁটে ব্যথা, ফোলাভাব বা সকালে ঘুম থেকে উঠলে জড়তা সোরিয়াটিক আর্থ্রাইটিসের লক্ষণ হতে পারে—দ্রুত পরীক্ষা করানো জরুরি।',
      titleEn: 'Report joint pain or morning stiffness early',
      bodyEn:
          'Pain, swelling, or morning stiffness in fingers, wrists, knees, or lower back can signal psoriatic arthritis. Early evaluation helps protect joints.',
      author: 'সোরিয়াসিস সহায়িকা টিম',
      source: 'auto',
    ),
    PublicTip(
      id: 'local-doc-005',
      category: 'ডাক্তারের পরামর্শ',
      title: 'নতুন ওষুধ নেওয়ার আগে বর্তমান তালিকা দেখান',
      content:
          'জ্বর, রক্তচাপ বা অন্য কোনো সমস্যার জন্য নতুন ওষুধ শুরুর আগে চিকিৎসককে আপনার সোরিয়াসিস ও চলমান সব ওষুধের তালিকা (প্রেসক্রিপশন ভল্ট থেকে) দেখান।',
      titleBn: 'নতুন ওষুধ নেওয়ার আগে বর্তমান তালিকা দেখান',
      bodyBn:
          'জ্বর, রক্তচাপ বা অন্য কোনো সমস্যার জন্য নতুন ওষুধ শুরুর আগে চিকিৎসককে আপনার সোরিয়াসিস ও চলমান সব ওষুধের তালিকা (প্রেসক্রিপশন ভল্ট থেকে) দেখান।',
      titleEn: 'Share your medication list before new prescriptions',
      bodyEn:
          'Some unrelated medicines can affect psoriasis. Show your active prescriptions and vault records before starting any new medication.',
      author: 'সোরিয়াসিস সহায়িকা টিম',
      source: 'auto',
    ),
    PublicTip(
      id: 'local-doc-006',
      category: 'ডাক্তারের পরামর্শ',
      title: 'সকালের মৃদু রোদ নিয়ে চিকিৎসকের পরামর্শ নিন',
      content:
          'অনেকের ক্ষেত্রে সকালের মৃদু রোদ উপকারী হতে পারে, তবে অতিরিক্ত রোদে ত্বক পুড়ে ফ্লেয়ার-আপ বাড়তে পারে। কতটুকু সময় নিরাপদ তা ডার্মাটোলজিস্টের কাছে জেনে নিন।',
      titleBn: 'সকালের মৃদু রোদ নিয়ে চিকিৎসকের পরামর্শ নিন',
      bodyBn:
          'অনেকের ক্ষেত্রে সকালের মৃদু রোদ উপকারী হতে পারে, তবে অতিরিক্ত রোদে ত্বক পুড়ে ফ্লেয়ার-আপ বাড়তে পারে। কতটুকু সময় নিরাপদ তা ডার্মাটোলজিস্টের কাছে জেনে নিন।',
      titleEn: 'Ask your doctor about safe sunlight exposure',
      bodyEn:
          'Brief morning sunlight helps some people, while sunburn can trigger flares. Ask your dermatologist how much sun exposure is safe for your skin.',
      author: 'সোরিয়াসিস সহায়িকা টিম',
      source: 'auto',
    ),
    PublicTip(
      id: 'local-doc-007',
      category: 'ডাক্তারের পরামর্শ',
      title: 'জ্বর, পুঁজ বা হঠাৎ লালচে ভাব বাড়লে দ্রুত দেখান',
      content:
          'দাগের জায়গায় পুঁজ, অতিরিক্ত গরম ভাব, দ্রুত লালচে ভাব ছড়িয়ে পড়া বা জ্বর হলে এটি সংক্রমণের লক্ষণ হতে পারে—বিলম্ব না করে চিকিৎসকের শরণাপন্ন হোন।',
      titleBn: 'জ্বর, পুঁজ বা হঠাৎ লালচে ভাব বাড়লে দ্রুত দেখান',
      bodyBn:
          'দাগের জায়গায় পুঁজ, অতিরিক্ত গরম ভাব, দ্রুত লালচে ভাব ছড়িয়ে পড়া বা জ্বর হলে এটি সংক্রমণের লক্ষণ হতে পারে—বিলম্ব না করে চিকিৎসকের শরণাপন্ন হোন।',
      titleEn: 'Seek prompt care for fever, pus, or spreading redness',
      bodyEn:
          'Pus, warmth, severe swelling, fever, or rapidly spreading redness can be signs of infection or a severe flare. Get checked right away.',
      author: 'সোরিয়াসিস সহায়িকা টিম',
      source: 'auto',
    ),
    PublicTip(
      id: 'local-doc-008',
      category: 'ডাক্তারের পরামর্শ',
      title: 'সোরিয়াসিস মোটেও ছোঁয়াচে রোগ নয়',
      content:
          'পরিবারের সদস্য ও সহকর্মীদের নিশ্চিন্ত থাকতে জানান যে একসাথে থাকা, খাবার খাওয়া বা স্পর্শ করার মাধ্যমে সোরিয়াসিস কখনো অন্যের শরীরে ছড়ায় না।',
      titleBn: 'সোরিয়াসিস মোটেও ছোঁয়াচে রোগ নয়',
      bodyBn:
          'পরিবারের সদস্য ও সহকর্মীদের নিশ্চিন্ত থাকতে জানান যে একসাথে থাকা, খাবার খাওয়া বা স্পর্শ করার মাধ্যমে সোরিয়াসিস কখনো অন্যের শরীরে ছড়ায় না।',
      titleEn: 'Psoriasis is not contagious',
      bodyEn:
          'Reassure family and friends that psoriasis cannot spread through touch, sharing meals, or living together—it is an autoimmune skin condition.',
      author: 'সোরিয়াসিস সহায়িকা টিম',
      source: 'auto',
    ),
    PublicTip(
      id: 'local-doc-009',
      category: 'ডাক্তারের পরামর্শ',
      title: 'চিকিৎসার উন্নতি দেখতে ধৈর্য ও নিয়মিততা রাখুন',
      content:
          'সোরিয়াসিসের মলম বা ওষুধে দৃশ্যমান উন্নতি আসতে কয়েক সপ্তাহ সময় লাগতে পারে। সময়মতো ওষুধের রিমাইন্ডার অনুসরণ করুন এবং ফলো-আপ মিস করবেন না।',
      titleBn: 'চিকিৎসার উন্নতি দেখতে ধৈর্য ও নিয়মিততা রাখুন',
      bodyBn:
          'সোরিয়াসিসের মলম বা ওষুধে দৃশ্যমান উন্নতি আসতে কয়েক সপ্তাহ সময় লাগতে পারে। সময়মতো ওষুধের রিমাইন্ডার অনুসরণ করুন এবং ফলো-আপ মিস করবেন না।',
      titleEn: 'Stay consistent and give treatments time to work',
      bodyEn:
          'Visible improvement from psoriasis treatments can take several weeks. Follow your medication reminders consistently and attend scheduled follow-ups.',
      author: 'সোরিয়াসিস সহায়িকা টিম',
      source: 'auto',
    ),
  ];

  /// Returns exactly [dailyTipsCount] = 1 deterministic daily tip for [date]
  /// (or today's local date `YYYY-MM-DD`). Works 100% offline.
  static PublicTip getTodayTip({DateTime? date, String? dateIso}) {
    final DateTime target;
    if (dateIso != null && dateIso.trim().isNotEmpty) {
      target = DateTime.tryParse(dateIso.trim()) ?? DateTime.now();
    } else {
      target = date ?? DateTime.now();
    }
    final normalizedUtc = DateTime.utc(target.year, target.month, target.day);
    final dayOffset = normalizedUtc.difference(_epoch).inDays.abs();
    final selected = tips[dayOffset % tips.length];
    return selected.copyWith(date: BnFormat.dateIso(target));
  }
}
