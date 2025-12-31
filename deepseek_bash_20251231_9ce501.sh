#!/bin/bash

# ========================================================
# AUTO APK SIGNER - نسخه تمام خودکار
# تمام پیش‌نیازها به صورت خودکار دانلود و نصب می‌شوند
# فقط آدرس APK را بدهید!
# ========================================================

# تنظیمات رنگ
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
PURPLE='\033[0;35m'
CYAN='\033[0;36m'
NC='\033[0m'
BOLD='\033[1m'

# آیکون‌ها
CHECK="✅"
CROSS="❌"
WARN="⚠️"
INFO="ℹ️"
ROCKET="🚀"
SHIELD="🛡️"
DOWNLOAD="⬇️"
GEAR="⚙️"

# پوشه‌های کار
WORK_DIR="$HOME/apk_signer_tool"
SDK_DIR="$WORK_DIR/android_sdk"
TOOLS_DIR="$WORK_DIR/tools"
KEYSTORE_DIR="$WORK_DIR/keystore"

# ایجاد پوشه‌های لازم
mkdir -p "$WORK_DIR" "$SDK_DIR" "$TOOLS_DIR" "$KEYSTORE_DIR"

# تابع نمایش هدر
show_header() {
    clear
    echo -e "${PURPLE}"
    echo "╔══════════════════════════════════════════════════════════════════╗"
    echo "║           ${BOLD}AUTO APK SIGNER - NO SETUP REQUIRED${NC}${PURPLE}             ║"
    echo "║        ${SHIELD} تمام پیش‌نیازها خودکار نصب می‌شوند ${SHIELD}       ║"
    echo "╚══════════════════════════════════════════════════════════════════╝"
    echo -e "${NC}"
}

# تابع نمایش پیشرفت
progress() {
    echo -e "${CYAN}${INFO} $1...${NC}"
}

# تابع موفقیت
success() {
    echo -e "${GREEN}${CHECK} $1${NC}"
}

# تابع خطا
error() {
    echo -e "${RED}${CROSS} $1${NC}"
}

# تابع بررسی و نصب Java
install_java() {
    progress "بررسی نصب Java"
    
    if command -v java &> /dev/null; then
        success "Java از قبل نصب شده است"
        return 0
    fi
    
    progress "در حال نصب Java..."
    
    # تشخیص توزیع لینوکس
    if [ -f /etc/debian_version ]; then
        # Debian/Ubuntu
        sudo apt-get update
        sudo apt-get install -y openjdk-11-jdk-headless 2>/dev/null || sudo apt-get install -y default-jdk
    elif [ -f /etc/redhat-release ]; then
        # RHEL/CentOS/Fedora
        sudo yum install -y java-11-openjdk-devel 2>/dev/null || sudo yum install -y java-devel
    elif [ -f /etc/arch-release ]; then
        # Arch Linux
        sudo pacman -S --noconfirm jdk11-openjdk 2>/dev/null || sudo pacman -S --noconfirm jdk-openjdk
    elif [[ "$OSTYPE" == "darwin"* ]]; then
        # macOS
        if ! command -v brew &> /dev/null; then
            error "Homebrew یافت نشد. لطفا ابتدا Homebrew را نصب کنید"
            return 1
        fi
        brew install openjdk@11
    else
        # سایر توزیع‌ها - دانلود مستقیم JDK
        progress "دانلود Java JDK..."
        wget -q "https://download.java.net/java/GA/jdk11/9/GPL/openjdk-11.0.2_linux-x64_bin.tar.gz" -O "$TOOLS_DIR/jdk.tar.gz"
        tar -xzf "$TOOLS_DIR/jdk.tar.gz" -C "$TOOLS_DIR"
        export JAVA_HOME="$TOOLS_DIR/jdk-11.0.2"
        export PATH="$JAVA_HOME/bin:$PATH"
    fi
    
    if command -v java &> /dev/null; then
        success "Java با موفقیت نصب شد"
        return 0
    else
        error "نصب Java ناموفق بود"
        return 1
    fi
}

# تابع دانلود و نصب Android SDK
install_android_sdk() {
    progress "بررسی Android SDK"
    
    # بررسی وجود sdkmanager
    if [ -f "$SDK_DIR/cmdline-tools/latest/bin/sdkmanager" ]; then
        success "Android SDK از قبل نصب شده است"
        return 0
    fi
    
    progress "دانلود Android Command Line Tools..."
    
    # دانلود tools
    if [[ "$OSTYPE" == "darwin"* ]]; then
        # macOS
        wget -q "https://dl.google.com/android/repository/commandlinetools-mac-9477386_latest.zip" -O "$TOOLS_DIR/cmdline-tools.zip"
    else
        # Linux
        wget -q "https://dl.google.com/android/repository/commandlinetools-linux-9477386_latest.zip" -O "$TOOLS_DIR/cmdline-tools.zip"
    fi
    
    if [ ! -f "$TOOLS_DIR/cmdline-tools.zip" ]; then
        error "دانلود Android Tools ناموفق بود"
        return 1
    fi
    
    progress "نصب Android SDK..."
    
    # اکسترکت
    mkdir -p "$SDK_DIR/cmdline-tools"
    unzip -q "$TOOLS_DIR/cmdline-tools.zip" -d "$SDK_DIR/cmdline-tools"
    mv "$SDK_DIR/cmdline-tools/cmdline-tools" "$SDK_DIR/cmdline-tools/latest"
    
    # تنظیم متغیرهای محیطی
    export ANDROID_SDK_ROOT="$SDK_DIR"
    export PATH="$SDK_DIR/cmdline-tools/latest/bin:$PATH"
    
    # پذیرش لایسنس‌ها
    progress "پذیرش لایسنس‌های Android SDK..."
    yes | "$SDK_DIR/cmdline-tools/latest/bin/sdkmanager" --licenses > /dev/null 2>&1
    
    # نصب build-tools
    progress "نصب Build Tools..."
    "$SDK_DIR/cmdline-tools/latest/bin/sdkmanager" "build-tools;33.0.0" "platform-tools" > /dev/null 2>&1
    
    success "Android SDK با موفقیت نصب شد"
    return 0
}

# تابع بررسی ابزارها
check_tools() {
    progress "بررسی ابزارهای ضروری..."
    
    # تنظیم PATH
    export PATH="$SDK_DIR/build-tools/33.0.0:$SDK_DIR/platform-tools:$PATH"
    
    # بررسی keytool
    if ! command -v keytool &> /dev/null; then
        error "keytool یافت نشد"
        return 1
    fi
    success "keytool آماده است"
    
    # بررسی apksigner
    if [ ! -f "$SDK_DIR/build-tools/33.0.0/apksigner" ]; then
        error "apksigner یافت نشد"
        return 1
    fi
    success "apksigner آماده است"
    
    # بررسی zipalign
    if [ ! -f "$SDK_DIR/build-tools/33.0.0/zipalign" ]; then
        error "zipalign یافت نشد"
        return 1
    fi
    success "zipalign آماده است"
    
    return 0
}

# تابع دریافت فایل APK
get_apk_file() {
    if [ $# -eq 0 ]; then
        echo -e "${YELLOW}لطفا مسیر فایل APK را وارد کنید:${NC}"
        read -e -p "> " APK_PATH
    else
        APK_PATH="$1"
    fi
    
    # بررسی وجود فایل
    if [ ! -f "$APK_PATH" ]; then
        error "فایل '$APK_PATH' یافت نشد!"
        exit 1
    fi
    
    # بررسی پسوند
    if [[ "$APK_PATH" != *.apk ]]; then
        error "فایل باید پسوند .apk داشته باشد!"
        exit 1
    fi
    
    APK_NAME=$(basename "$APK_PATH")
    APK_DIR=$(dirname "$APK_PATH")
    
    success "فایل APK شناسایی شد: $APK_NAME"
    echo "$APK_PATH"
}

# تابع ایجاد keystore
create_keystore() {
    local keystore_path="$KEYSTORE_DIR/super_key.jks"
    
    if [ -f "$keystore_path" ]; then
        success "Keystore از قبل وجود دارد"
        echo "$keystore_path"
        return 0
    fi
    
    progress "ایجاد keystore جدید با RSA-4096..."
    
    # رمزهای عبور تصادفی
    STORE_PASS=$(openssl rand -base64 32 | tr -dc 'a-zA-Z0-9' | head -c16)
    KEY_PASS=$(openssl rand -base64 32 | tr -dc 'a-zA-Z0-9' | head -c16)
    
    # ذخیره رمزها
    echo "STORE_PASS=$STORE_PASS" > "$KEYSTORE_DIR/passwords.txt"
    echo "KEY_PASS=$KEY_PASS" >> "$KEYSTORE_DIR/passwords.txt"
    chmod 600 "$KEYSTORE_DIR/passwords.txt"
    
    # ایجاد keystore
    keytool -genkeypair -v \
        -keystore "$keystore_path" \
        -alias "super_alias" \
        -keyalg RSA \
        -keysize 4096 \
        -validity 10000 \
        -storepass "$STORE_PASS" \
        -keypass "$KEY_PASS" \
        -dname "CN=Android Developer, OU=Development, O=MyApp, L=Tehran, ST=Tehran, C=IR" \
        2>/dev/null
    
    if [ $? -eq 0 ]; then
        success "Keystore با موفقیت ایجاد شد"
        echo "$keystore_path"
        return 0
    else
        error "خطا در ایجاد keystore"
        return 1
    fi
}

# تابع sign کردن APK
sign_apk() {
    local apk_path="$1"
    local keystore_path="$2"
    
    # اطلاعات فایل
    APK_BASE=$(basename "$apk_path" .apk)
    OUTPUT_APK="${APK_BASE}_signed_$(date +%Y%m%d_%H%M%S).apk"
    ALIGNED_APK="${APK_BASE}_aligned.apk"
    
    # خواندن رمزها
    source "$KEYSTORE_DIR/passwords.txt"
    
    echo -e "\n${BLUE}══════════════════════════════════════════${NC}"
    progress "مرحله 1: بهینه‌سازی با zipalign"
    
    "$SDK_DIR/build-tools/33.0.0/zipalign" -v -p 4 "$apk_path" "$ALIGNED_APK"
    
    if [ $? -ne 0 ]; then
        error "خطا در zipalign"
        return 1
    fi
    success "zipalign تکمیل شد"
    
    echo -e "\n${BLUE}══════════════════════════════════════════${NC}"
    progress "مرحله 2: sign کردن با RSA-4096 (v1+v2+v3)"
    
    "$SDK_DIR/build-tools/33.0.0/apksigner" sign \
        --ks "$keystore_path" \
        --ks-key-alias "super_alias" \
        --ks-pass "pass:$STORE_PASS" \
        --key-pass "pass:$KEY_PASS" \
        --v1-signing-enabled true \
        --v2-signing-enabled true \
        --v3-signing-enabled true \
        --out "$OUTPUT_APK" \
        "$ALIGNED_APK"
    
    if [ $? -ne 0 ]; then
        error "خطا در sign کردن"
        rm -f "$ALIGNED_APK"
        return 1
    fi
    success "sign کردن تکمیل شد"
    
    # حذف فایل موقت
    rm -f "$ALIGNED_APK"
    
    echo -e "\n${BLUE}══════════════════════════════════════════${NC}"
    progress "مرحله 3: بررسی نهایی"
    
    "$SDK_DIR/build-tools/33.0.0/apksigner" verify --verbose "$OUTPUT_APK"
    
    if [ $? -eq 0 ]; then
        echo -e "\n${GREEN}${BOLD}${CHECK}${CHECK}${CHECK} عملیات موفقیت‌آمیز بود! ${CHECK}${CHECK}${CHECK}${NC}"
        echo "$OUTPUT_APK"
        return 0
    else
        error "بررسی نهایی ناموفق بود"
        return 1
    fi
}

# تابع نمایش راهنما
show_help() {
    echo -e "${YELLOW}راهنمای استفاده:${NC}"
    echo "  ./auto_apk_signer.sh [مسیر فایل APK]"
    echo ""
    echo -e "${YELLOW}مثال:${NC}"
    echo "  ./auto_apk_signer.sh app.apk"
    echo "  ./auto_apk_signer.sh"
    echo ""
    echo -e "${YELLOW}نکات:${NC}"
    echo "  • تمام پیش‌نیازها به صورت خودکار دانلود می‌شوند"
    echo "  • keystore با RSA-4096 ایجاد می‌شود"
    echo "  • فایل نهایی در همان پوشه ذخیره می‌شود"
    echo "  • رمزهای keystore در $KEYSTORE_DIR/passwords.txt ذخیره می‌شوند"
}

# تابع اصلی
main() {
    show_header
    
    # بررسی آرگومان help
    if [[ "$1" == "--help" ]] || [[ "$1" == "-h" ]]; then
        show_help
        exit 0
    fi
    
    echo -e "${YELLOW}${BOLD}${ROCKET} شروع فرآیند خودکار Sign کردن APK${NC}"
    echo -e "${YELLOW}لطفا صبر کنید...${NC}\n"
    
    # نصب Java
    if ! install_java; then
        error "نصب Java ناموفق بود. لطفا دستی نصب کنید:"
        echo "sudo apt install openjdk-11-jdk"
        exit 1
    fi
    
    # نصب Android SDK
    if ! install_android_sdk; then
        error "نصب Android SDK ناموفق بود"
        exit 1
    fi
    
    # بررسی ابزارها
    if ! check_tools; then
        error "برخی ابزارها ناموفق بودند"
        exit 1
    fi
    
    echo -e "\n${GREEN}${BOLD}✅ تمام پیش‌نیازها آماده شدند!${NC}\n"
    
    # دریافت فایل APK
    APK_PATH=$(get_apk_file "$@")
    
    # ایجاد keystore
    KEYSTORE_PATH=$(create_keystore)
    if [ $? -ne 0 ]; then
        exit 1
    fi
    
    # sign کردن APK
    echo -e "\n${PURPLE}${BOLD}${GEAR} شروع فرآیند Sign کردن...${NC}"
    SIGNED_APK=$(sign_apk "$APK_PATH" "$KEYSTORE_PATH")
    
    if [ $? -eq 0 ]; then
        echo -e "\n${GREEN}══════════════════════════════════════════${NC}"
        echo -e "${GREEN}${BOLD}🎉 عملیات با موفقیت کامل شد! 🎉${NC}"
        echo -e "${GREEN}══════════════════════════════════════════${NC}"
        echo -e "\n📁 ${BOLD}فایل اصلی:${NC} $APK_PATH"
        echo -e "📁 ${BOLD}فایل signed شده:${NC} $SIGNED_APK"
        echo -e "🔐 ${BOLD}keystore:${NC} $KEYSTORE_PATH"
        echo -e "🔑 ${BOLD}رمزها:${NC} $KEYSTORE_DIR/passwords.txt"
        echo -e "\n${YELLOW}${BOLD}برای نصب روی دستگاه:${NC}"
        echo -e "adb install $SIGNED_APK"
        echo -e "\n${YELLOW}${BOLD}برای بررسی signature:${NC}"
        echo -e "apksigner verify --verbose $SIGNED_APK"
        
        # نمایش اندازه فایل
        ORIG_SIZE=$(du -h "$APK_PATH" | cut -f1)
        NEW_SIZE=$(du -h "$SIGNED_APK" | cut -f1)
        echo -e "\n${BLUE}${BOLD}اندازه فایل:${NC} $ORIG_SIZE → $NEW_SIZE"
        
        # پیشنهاد پاکسازی
        echo -e "\n${YELLOW}برای پاکسازی فایل‌های موقت:${NC}"
        echo "rm -rf $WORK_DIR"
    else
        error "عملیات sign کردن ناموفق بود"
        exit 1
    fi
}

# اجرای اصلی
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    main "$@"
fi