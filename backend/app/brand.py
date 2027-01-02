"""Server brend sozlamalari: Namuna Kafel.

Namuna Kafel va NTJ bitta server kodini ishlatadi; ikkala ombor orasida faqat shu fayl
farq qiladi. Render muhitidagi COMPANY_* o'zgaruvchilari bu qiymatlardan ustun turadi.
"""
ID = "kafel"
API_TITLE = "Namuna Kafel API"
COMPANY_NAME = "NAMUNA KAFEL"
COMPANY_SHORT = "Namuna Kafel"
BUSINESS_TYPE = "Kafel va keramogranit savdosi"
ADDRESS = "Tinchlik ko‘chasi, 10-uy"
PHONES = ["+998 (91) 055-56-55", "+998 (90) 155-99-55"]
BACKUP_HEADER = "NAMUNA KAFEL ERP TO'LIQ ZAXIRA NUSXASI"
# Standart xesh yo'q: faqat MASTER_PASSWORD_HASH / ADMIN_PASSWORD_HASH orqali
DEFAULT_MASTER_USERNAME = "azizbek"
DEFAULT_MASTER_HASH = "pbkdf2_sha256$240000$A33pJEr1F0x_cwrX_SD9ag$e5rvdMR02N5yCtAVya4JmBoRUoH7tiZ2AmsDSmJ1NcA"
DEFAULT_ADMIN_HASH = ""
# Bo'sh bazada namunaviy mahsulot va bildirishnomalar (SEED_SAMPLE_DATA=0/1 ustun turadi)
SEED_SAMPLE_DATA = False
# AI Reklama Studio: Kafel'da o'chiq (server /studio yo'llarini yopadi, tashqi AI xizmatiga hech narsa ketmaydi)
STUDIO_ENABLED = False
