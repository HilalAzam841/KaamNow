"""Adds starter skills-test questions for a few services. Safe to run again: a service that already
has questions is left alone. Admins can change or switch off any of them under Admin -> Skill questions."""
from django.core.management.base import BaseCommand

from apps.catalog.models import ServiceCategory
from apps.skills.models import SkillQuestion

# (question, Urdu question, answers, Urdu answers, right answer from 0)
STARTER = {
    "electrician": [
        ("Before changing a switch or socket, what do you do first?",
         "سوئچ یا ساکٹ بدلنے سے پہلے سب سے پہلے کیا کرتے ہیں؟",
         ["Switch off its breaker and check with a tester", "Work quickly with dry hands", "Unplug the fridge", "Nothing, it is safe"],
         ["اس کا بریکر بند کر کے ٹیسٹر سے چیک کرتے ہیں", "خشک ہاتھوں سے جلدی کام کرتے ہیں", "فریج کا پلگ نکالتے ہیں", "کچھ نہیں، یہ محفوظ ہے"], 0),
        ("Which wire is the earth wire in Pakistani house wiring?",
         "پاکستانی گھریلو وائرنگ میں ارتھ کی تار کون سی ہوتی ہے؟",
         ["Red", "Black", "Green or green-yellow", "Blue"],
         ["لال", "کالی", "ہری یا ہری پیلی", "نیلی"], 2),
        ("A breaker trips every time the AC starts. What is the most likely cause?",
         "اے سی چلتے ہی ہر بار بریکر گر جاتا ہے۔ سب سے زیادہ ممکنہ وجہ کیا ہے؟",
         ["The bulb is loose", "The breaker or wire is too small for the AC", "Low water pressure", "The remote battery"],
         ["بلب ڈھیلا ہے", "بریکر یا تار اے سی کے لیے چھوٹی ہے", "پانی کا دباؤ کم ہے", "ریموٹ کی بیٹری"], 1),
        ("Which tool shows if a wire is live without touching the copper?",
         "کون سا اوزار تانبے کو چھوئے بغیر بتاتا ہے کہ تار میں کرنٹ ہے؟",
         ["Hammer", "Voltage tester", "Spirit level", "Measuring tape"],
         ["ہتھوڑی", "وولٹیج ٹیسٹر", "اسپرٹ لیول", "فیتہ"], 1),
        ("What size wire is usually used for a 1.5 ton AC line?",
         "ڈیڑھ ٹن اے سی کی لائن کے لیے عام طور پر کون سی تار لگتی ہے؟",
         ["3/29", "7/29", "1/18", "Speaker wire"],
         ["3/29", "7/29", "1/18", "اسپیکر کی تار"], 1),
    ],
    "plumber": [
        ("Before fixing a leaking tap, what do you do first?",
         "ٹپکتی ٹونٹی ٹھیک کرنے سے پہلے سب سے پہلے کیا کرتے ہیں؟",
         ["Close the water valve", "Turn the tap fully on", "Call the electrician", "Pour hot water on it"],
         ["پانی کا والو بند کرتے ہیں", "ٹونٹی پوری کھول دیتے ہیں", "الیکٹریشن کو بلاتے ہیں", "اس پر گرم پانی ڈالتے ہیں"], 0),
        ("What is thread tape (Teflon tape) used for?",
         "ٹیفلون ٹیپ کس کام آتی ہے؟",
         ["Holding wires together", "Sealing pipe threads so they don't leak", "Marking pipes", "Cleaning drains"],
         ["تاریں جوڑنے کے لیے", "پائپ کی چوڑیوں کو سیل کرنے کے لیے تاکہ رساؤ نہ ہو", "پائپوں پر نشان لگانے کے لیے", "نالیاں صاف کرنے کے لیے"], 1),
        ("A sink drains slowly. What do you try first?",
         "سنک سے پانی آہستہ نکلتا ہے۔ سب سے پہلے کیا آزماتے ہیں؟",
         ["Replace the whole pipe", "Clean the trap and use a plunger", "Add more water", "Paint the pipe"],
         ["پورا پائپ بدلتے ہیں", "ٹریپ صاف کر کے پلنجر استعمال کرتے ہیں", "مزید پانی ڈالتے ہیں", "پائپ پر رنگ کرتے ہیں"], 1),
        ("Which pipe is commonly used for hot water lines?",
         "گرم پانی کی لائن کے لیے عام طور پر کون سا پائپ لگتا ہے؟",
         ["PPR pipe", "Thin PVC drain pipe", "Garden hose", "Electrical conduit"],
         ["پی پی آر پائپ", "پتلا پی وی سی نالی کا پائپ", "باغ کا پائپ", "بجلی کا کنڈیوٹ"], 0),
        ("The toilet tank keeps filling and never stops. What is usually faulty?",
         "فلش کی ٹینکی بھرتی رہتی ہے اور رکتی نہیں۔ عام طور پر کیا خراب ہوتا ہے؟",
         ["The seat cover", "The float valve or flapper", "The floor tiles", "The light switch"],
         ["سیٹ کور", "فلوٹ والو یا فلیپر", "فرش کی ٹائلیں", "بتی کا سوئچ"], 1),
    ],
    "ac-technician": [
        ("An AC runs but does not cool. What do you check first?",
         "اے سی چل رہا ہے مگر ٹھنڈا نہیں کرتا۔ سب سے پہلے کیا چیک کرتے ہیں؟",
         ["Dirty filters and the outdoor unit", "The TV remote", "The water tank", "The door lock"],
         ["گندے فلٹر اور باہر والا یونٹ", "ٹی وی کا ریموٹ", "پانی کی ٹینکی", "دروازے کا تالا"], 0),
        ("Which gas do most new inverter ACs in Pakistan use?",
         "پاکستان میں زیادہ تر نئے انورٹر اے سی کون سی گیس استعمال کرتے ہیں؟",
         ["LPG", "R-410A or R-32", "Oxygen", "CNG"],
         ["ایل پی جی", "R-410A یا R-32", "آکسیجن", "سی این جی"], 1),
        ("What tool is used to check the gas pressure of an AC?",
         "اے سی کی گیس کا پریشر چیک کرنے کے لیے کون سا اوزار استعمال ہوتا ہے؟",
         ["Gauge manifold", "Screwdriver", "Spirit level", "Drill"],
         ["گیج مینی فولڈ", "پیچ کس", "اسپرٹ لیول", "ڈرل"], 0),
        ("Water drips from the indoor unit. What is the usual cause?",
         "اندر والے یونٹ سے پانی ٹپکتا ہے۔ عام وجہ کیا ہے؟",
         ["Too much gas", "A blocked or loose drain pipe", "A weak remote battery", "High voltage"],
         ["گیس زیادہ ہے", "ڈرین پائپ بند یا ڈھیلا ہے", "ریموٹ کی بیٹری کمزور ہے", "وولٹیج زیادہ ہے"], 1),
        ("After fitting an AC, why do you vacuum the pipes before opening the gas?",
         "اے سی لگانے کے بعد گیس کھولنے سے پہلے پائپوں کا ویکیوم کیوں کرتے ہیں؟",
         ["To remove air and moisture", "To make it quieter", "To clean the filters", "It is not needed"],
         ["ہوا اور نمی نکالنے کے لیے", "آواز کم کرنے کے لیے", "فلٹر صاف کرنے کے لیے", "اس کی ضرورت نہیں"], 0),
    ],
}


class Command(BaseCommand):
    help = "Add starter skills-test questions (electrician, plumber, AC technician) where none exist."

    def handle(self, *args, **options):
        for slug, rows in STARTER.items():
            category = ServiceCategory.objects.filter(slug=slug).first()
            if category is None or SkillQuestion.objects.filter(category=category).exists():
                continue
            for text, text_ur, choices, choices_ur, correct in rows:
                SkillQuestion.objects.create(category=category, text=text, text_ur=text_ur, choices=choices,
                                             choices_ur=choices_ur, correct_choice=correct)
            self.stdout.write(f"{category.name}: {len(rows)} questions added")
