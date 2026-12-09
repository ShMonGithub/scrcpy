# =====================================================================
#  scrcpy-lang.ps1 (v8.2) - texts of the phone setup guide, 3 languages
#  PURPOSE : every sentence of the guide window, in English (en),
#            French (fr) and Persian (fa). The language is the language
#            of the PHONE'S MENUS, so the steps name the menus the user
#            really sees on the phone.
#  INPUT   : none (defines $script:Lang; loaded by scrcpy-guide.ps1)
#  ADD A LANGUAGE : copy one block, translate every value, keep the keys.
#  NOTE    : save this file as UTF-8 WITH BOM (Windows PowerShell 5.1).
# =====================================================================
$script:Lang = [ordered]@{
    en = @{
        Name = 'English'
        Rtl = $false
        Font = 'Consolas'
        Num = '{0}. '
        Title = 'Phone setup guide - about one minute, only once'
        LangLabel = 'Language of the phone menus:'
        Info = 'Android asks you to switch on USB debugging and approve this PC yourself (a security rule that no software can skip). Answer the questions below. The steps use the menu names of the language you pick.'
        Q1 = '1. Whose phone is it?'
        Own = 'My own phone'
        Child = 'A child''s phone (managed by a parent app)'
        Q2 = '2. Parental-control app used by the parent (child''s phone only)'
        Q3 = '3. Phone brand:'
        DevVisible = 'Developer options already visible'
        StGrey = 'Waiting for the phone...'
        StOrange = 'The phone is seen but needs you: follow the steps above.'
        StGreen = 'Phone connected and working. You can close this window.'
        StRed = 'Error: see scrcpy-tray.log or create a diagnostic report.'
        Auto = 'Open this guide automatically when USB debugging is not available'
        Close = 'Close'
        HParent = '=== 1. ON THE PARENT''S PHONE (or any web browser) ==='
        HChild = '=== 2. ON THE CHILD''S PHONE ==='
        HPc = '=== 3. ON THE PC ==='
        HOwnPhone = '=== ON THE PHONE ==='
        HOwnPc = '=== ON THE PC ==='
        HAfter = '=== AFTERWARDS (optional) ==='
        ChildKeep = 'Keep the phone connected to the internet for a minute so the parent''s change arrives.'
        ShowDev = 'Show Developer options (hidden until you do this once): {0}'
        UsbDbg = 'Turn on USB debugging: {0}'
        NotAllowed = 'If it says the action is not allowed, or the switch is greyed out, step 1 has not reached the phone yet: wait and retry.'
        Pin = 'On recent Android versions the phone may ask for the Parental Controls PIN.'
        After = 'Developer options also lets a child bypass screen-time limits from a PC. Many parents switch the Developer options setting OFF again in the parent app when they are done.'
        Tip = 'Tip: if you cannot find a menu, open Settings and use the search box at the top.'
        Pc = @(
            'Keep the tray app running (phone icon near the clock).',
            'Plug the phone in with a DATA cable (a charge-only cable will not work) and unlock the phone.',
            'Wait up to a minute. The icon turns orange while it waits for you.',
            'On the phone, tap "Allow" on the box "Allow USB debugging?" (tick "Always allow from this computer").',
            'The mirror opens by itself and the icon turns green. If not, right-click the icon > "Open mirror now".',
            'Still stuck? Right-click the icon > "Create diagnostic report".'
        )
        Apps = @{
            familylink = 'Google Family Link'
            msfamily = 'Microsoft Family Safety'
            builtin = 'Android Parental Controls (Settings, PIN)'
            qustodio = 'Qustodio'
            norton = 'Norton Family'
            other = 'Other / not sure'
        }
        Parent = @{
            familylink = @(
                'Open the Family Link app and tap your child (or open familylink.google.com in any browser and select your child).',
                'Open "Controls", then scroll down to the child''s device (listed under the signed-in devices).',
                'Open that device''s settings and switch "Developer options" ON.',
                'Menu names change with app versions: look for the words "Developer options" or "developer".',
                'The child''s phone must be on, online and recently used, so that the change reaches it.'
            )
            builtin = @(
                'Nothing to do on the parent''s phone: with Android''s built-in Parental Controls (Settings > Parental Controls, Android 16 and later) the parent types the PIN on the CHILD''s phone when asked.'
            )
            msfamily = @(
                'Open the Microsoft Family Safety app (or account.microsoft.com/family), select the child, then the child''s device or app and permission settings.',
                'Look for a setting that allows changing device settings, "Developer options" or USB debugging.',
                'Not verified: I found no public documentation of such a switch. If you find none, pause the protection on the child''s phone for this one-time setup and turn it back on afterwards.'
            )
            qustodio = @(
                'Open the Qustodio parent app or the family portal, select the child and the device.',
                'Look for a rule about device settings, "Developer options" or USB debugging.',
                'Not verified for this app. If there is none, temporarily disable the protection on that device, then re-enable it afterwards.'
            )
            norton = @(
                'Open the Norton Family parent app or portal, select the child and the device.',
                'Look for a rule about device settings, "Developer options" or USB debugging.',
                'Not verified for this app. If there is none, temporarily disable the protection on that device, then re-enable it afterwards.'
            )
            other = @(
                'Open the parental-control app you use on the parent''s phone and select your child''s device.',
                'Look for a setting named "Developer options", "USB debugging" or "allow changes to settings", and allow it.',
                'If the app has no such setting, check its help page, or pause the protection for this one-time setup.'
            )
        }
        Brands = @{
            samsung = @{
                Name = 'Samsung Galaxy'
                Show = 'Settings > About phone > Software information. Tap "Build number" 7 times, then enter the phone PIN. "Developer mode has been turned on" means success.'
                Dev = 'Settings > scroll to the very bottom > Developer options. Make sure the switch at the top is ON. In the "Debugging" section switch "USB debugging" ON, then tap OK.'
                Extra = 'No box? Pull down the notification bar, tap "Charging this device via USB" and choose "Transferring files". Also switch OFF Settings > Security and privacy > Auto Blocker (it blocks USB debugging).'
            }
            pixel = @{
                Name = 'Google Pixel / stock Android'
                Show = 'Settings > About phone. Tap "Build number" 7 times, then enter the phone PIN.'
                Dev = 'Settings > System > Developer options. Make sure the switch at the top is ON. In the "Debugging" section switch "USB debugging" ON and tap OK.'
                Extra = 'No box? Pull down the notification bar, tap "Charging this device via USB" and choose "File transfer".'
            }
            xiaomi = @{
                Name = 'Xiaomi / Redmi / POCO'
                Show = 'Settings > About phone. Tap "OS version" (or "MIUI version") 7 times.'
                Dev = 'Settings > Additional settings > Developer options. Make sure the switch at the top is ON. In the "Debugging" section switch "USB debugging" ON and tap OK. (To control the phone from the PC also switch ON "USB debugging (Security settings)".)'
                Extra = 'No box? Pull down the notification bar > USB > "File transfer".'
            }
            other = @{
                Name = 'Other Android'
                Show = 'Settings > About phone (sometimes under "Software information"). Tap "Build number" 7 times.'
                Dev = 'Settings > Developer options (or System > Developer options). Make sure the switch at the top is ON, then find "USB debugging" (usually in the "Debugging" section) and switch it ON.'
                Extra = 'No box? Notification bar > USB > "File transfer".'
            }
        }
    }
    fr = @{
        Name = 'Français'
        Rtl = $false
        Font = 'Consolas'
        Num = '{0}. '
        Title = 'Guide de configuration du téléphone - environ une minute, une seule fois'
        LangLabel = 'Langue des menus du téléphone :'
        Info = 'Android exige que vous activiez vous-même le débogage USB et que vous approuviez ce PC (règle de sécurité qu''aucun logiciel ne peut contourner). Répondez aux questions ci-dessous. Les étapes utilisent les noms de menus de la langue choisie.'
        Q1 = '1. À qui est le téléphone ?'
        Own = 'Mon propre téléphone'
        Child = 'Le téléphone d''un enfant (géré par une application parentale)'
        Q2 = '2. Application de contrôle parental du parent (téléphone d''enfant uniquement)'
        Q3 = '3. Marque du téléphone :'
        DevVisible = 'Options de développement visibles'
        StGrey = 'En attente du téléphone...'
        StOrange = 'Le téléphone est détecté mais a besoin de vous : suivez les étapes ci-dessus.'
        StGreen = 'Téléphone connecté et fonctionnel. Vous pouvez fermer cette fenêtre.'
        StRed = 'Erreur : voir scrcpy-tray.log ou créer un rapport de diagnostic.'
        Auto = 'Ouvrir ce guide automatiquement quand le débogage USB n''est pas disponible'
        Close = 'Fermer'
        HParent = '=== 1. SUR LE TÉLÉPHONE DU PARENT (ou dans un navigateur web) ==='
        HChild = '=== 2. SUR LE TÉLÉPHONE DE L''ENFANT ==='
        HPc = '=== 3. SUR LE PC ==='
        HOwnPhone = '=== SUR LE TÉLÉPHONE ==='
        HOwnPc = '=== SUR LE PC ==='
        HAfter = '=== ENSUITE (facultatif) ==='
        ChildKeep = 'Gardez le téléphone connecté à Internet pendant une minute pour que la modification du parent arrive.'
        ShowDev = 'Faire apparaître les options de développement (masquées tant que vous ne l''avez pas fait une fois) : {0}'
        UsbDbg = 'Activer le débogage USB : {0}'
        NotAllowed = 'Si le téléphone indique que l''action n''est pas autorisée, ou si l''interrupteur est grisé, l''étape 1 n''est pas encore arrivée sur le téléphone : patientez et réessayez.'
        Pin = 'Sur les versions récentes d''Android, le téléphone peut demander le code du contrôle parental.'
        After = 'Les options pour les développeurs permettent aussi à un enfant de contourner les limites de temps d''écran depuis un PC. Beaucoup de parents désactivent de nouveau ce réglage dans l''application parentale une fois terminé.'
        Tip = 'Astuce : si vous ne trouvez pas un menu, ouvrez Paramètres et utilisez la barre de recherche en haut.'
        Pc = @(
            'Laissez l''application de la zone de notification active (icône de téléphone près de l''horloge).',
            'Branchez le téléphone avec un câble de DONNÉES (un câble de charge seule ne fonctionne pas) et déverrouillez-le.',
            'Attendez jusqu''à une minute. L''icône devient orange pendant qu''elle attend votre action.',
            'Sur le téléphone, touchez « Autoriser » dans la boîte « Autoriser le débogage USB ? » (cochez « Toujours autoriser sur cet ordinateur »).',
            'Le miroir s''ouvre tout seul et l''icône devient verte. Sinon, clic droit sur l''icône > « Open mirror now ».',
            'Toujours bloqué ? Clic droit sur l''icône > « Create diagnostic report ».'
        )
        Apps = @{
            familylink = 'Google Family Link'
            msfamily = 'Microsoft Family Safety'
            builtin = 'Contrôle parental Android (Paramètres, code)'
            qustodio = 'Qustodio'
            norton = 'Norton Family'
            other = 'Autre / je ne sais pas'
        }
        Parent = @{
            familylink = @(
                'Ouvrez l''application Family Link et touchez votre enfant (ou ouvrez familylink.google.com dans un navigateur et sélectionnez votre enfant).',
                'Ouvrez « Contrôles », puis faites défiler jusqu''à l''appareil de l''enfant (dans la liste des appareils connectés).',
                'Ouvrez les paramètres de cet appareil et activez « Options pour les développeurs ».',
                'Les noms de menus changent selon les versions de l''application : cherchez « options pour les développeurs » ou « développeur ».',
                'Le téléphone de l''enfant doit être allumé, en ligne et utilisé récemment, pour que la modification lui parvienne.'
            )
            builtin = @(
                'Rien à faire sur le téléphone du parent : avec le contrôle parental intégré d''Android (Paramètres > Contrôle parental, Android 16 et versions ultérieures), le parent saisit le code sur le téléphone de l''ENFANT lorsqu''il est demandé.'
            )
            msfamily = @(
                'Ouvrez l''application Microsoft Family Safety (ou account.microsoft.com/family), sélectionnez l''enfant, puis son appareil et ses autorisations.',
                'Cherchez un réglage autorisant la modification des paramètres de l''appareil, les « options pour les développeurs » ou le débogage USB.',
                'Non vérifié : je n''ai trouvé aucune documentation publique d''un tel réglage. À défaut, mettez la protection en pause sur le téléphone de l''enfant pour cette configuration unique, puis réactivez-la ensuite.'
            )
            qustodio = @(
                'Ouvrez l''application parent Qustodio ou le portail famille, puis sélectionnez l''enfant et l''appareil.',
                'Cherchez une règle sur les paramètres de l''appareil, les « options pour les développeurs » ou le débogage USB.',
                'Non vérifié pour cette application. À défaut, désactivez temporairement la protection sur cet appareil, puis réactivez-la ensuite.'
            )
            norton = @(
                'Ouvrez l''application parent Norton Family ou le portail, puis sélectionnez l''enfant et l''appareil.',
                'Cherchez une règle sur les paramètres de l''appareil, les « options pour les développeurs » ou le débogage USB.',
                'Non vérifié pour cette application. À défaut, désactivez temporairement la protection sur cet appareil, puis réactivez-la ensuite.'
            )
            other = @(
                'Ouvrez l''application de contrôle parental utilisée sur le téléphone du parent et sélectionnez l''appareil de votre enfant.',
                'Cherchez un réglage nommé « options pour les développeurs », « débogage USB » ou « autoriser les modifications des paramètres », et autorisez-le.',
                'Si l''application n''en a pas, consultez son aide en ligne ou mettez la protection en pause pour cette configuration unique.'
            )
        }
        Brands = @{
            samsung = @{
                Name = 'Samsung Galaxy'
                Show = 'Paramètres > À propos du téléphone > Informations sur le logiciel. Appuyez 7 fois sur « Numéro de version », puis saisissez le code PIN du téléphone. Le message « Le mode Développeur a été activé » indique que c''est réussi.'
                Dev = 'Paramètres > tout en bas > Options de développement. Vérifiez que l''interrupteur en haut est activé. Dans la section « Débogage », activez « Débogage USB », puis appuyez sur OK.'
                Extra = 'Pas de boîte de dialogue ? Faites glisser la barre de notifications vers le bas, touchez « Chargement de cet appareil via USB » et choisissez « Transfert de fichiers ». Désactivez aussi Paramètres > Sécurité et confidentialité > Auto Blocker (il bloque le débogage USB).'
            }
            pixel = @{
                Name = 'Google Pixel / Android pur'
                Show = 'Paramètres > À propos du téléphone. Appuyez 7 fois sur « Numéro de build », puis saisissez le code PIN.'
                Dev = 'Paramètres > Système > Options pour les développeurs. Vérifiez que l''interrupteur en haut est activé. Dans la section « Débogage », activez « Débogage USB » et appuyez sur OK.'
                Extra = 'Pas de boîte de dialogue ? Faites glisser la barre de notifications vers le bas, touchez « Chargement de cet appareil via USB » et choisissez « Transfert de fichiers ».'
            }
            xiaomi = @{
                Name = 'Xiaomi / Redmi / POCO'
                Show = 'Paramètres > À propos du téléphone. Appuyez 7 fois sur « Version MIUI » (ou « Numéro de build » / « Version d''OS »).'
                Dev = 'Paramètres > Paramètres supplémentaires > Options pour les développeurs. Vérifiez que l''interrupteur en haut est activé. Dans la section « Débogage », activez « Débogage USB » et appuyez sur OK. (Pour contrôler le téléphone depuis le PC, activez aussi « Débogage USB (Paramètres de sécurité) ».)'
                Extra = 'Pas de boîte de dialogue ? Barre de notifications > USB > « Transfert de fichiers ».'
            }
            other = @{
                Name = 'Autre Android'
                Show = 'Paramètres > À propos du téléphone (parfois sous « Informations sur le logiciel »). Appuyez 7 fois sur « Numéro de build ».'
                Dev = 'Paramètres > Options pour les développeurs (ou Système > Options pour les développeurs). Vérifiez que l''interrupteur en haut est activé, puis trouvez « Débogage USB » (souvent dans la section « Débogage ») et activez-le.'
                Extra = 'Pas de boîte de dialogue ? Barre de notifications > USB > « Transfert de fichiers ».'
            }
        }
    }
    fa = @{
        Name = 'فارسی'
        Rtl = $true
        Font = 'Tahoma'
        Num = '[{0}] '
        Title = 'راهنمای راه‌اندازی گوشی - حدود یک دقیقه، فقط یک بار'
        LangLabel = 'زبان منوهای گوشی:'
        Info = 'اندروید از شما می‌خواهد خودتان اشکال‌زدایی USB را روشن کنید و این کامپیوتر را تأیید کنید (یک قانون امنیتی که هیچ نرم‌افزاری نمی‌تواند آن را دور بزند). به پرسش‌های زیر پاسخ دهید. مراحل از نام منوهای زبانی که انتخاب می‌کنید استفاده می‌کنند.'
        Q1 = 'گوشی مال کیست؟'
        Own = 'گوشی خودم'
        Child = 'گوشی یک کودک (تحت مدیریت یک برنامه کنترل والدین)'
        Q2 = 'برنامهٔ کنترل والدین مورد استفادهٔ والد (فقط برای گوشی کودک)'
        Q3 = 'برند گوشی:'
        DevVisible = 'گزینه‌های توسعه‌دهنده/تهیه‌کننده پیداست'
        StGrey = 'در انتظار گوشی...'
        StOrange = 'گوشی دیده شد ولی به کار شما نیاز دارد: مراحل بالا را دنبال کنید.'
        StGreen = 'گوشی وصل شد و کار می‌کند. می‌توانید این پنجره را ببندید.'
        StRed = 'خطا: فایل scrcpy-tray.log را ببینید یا گزارش عیب‌یابی بسازید.'
        Auto = 'وقتی اشکال‌زدایی USB در دسترس نیست، این راهنما خودکار باز شود'
        Close = 'بستن'
        HParent = '=== بخش ۱: روی گوشی والد (یا در هر مرورگر وب) ==='
        HChild = '=== بخش ۲: روی گوشی کودک ==='
        HPc = '=== بخش ۳: روی کامپیوتر ==='
        HOwnPhone = '=== روی گوشی ==='
        HOwnPc = '=== روی کامپیوتر ==='
        HAfter = '=== پس از پایان کار (اختیاری) ==='
        ChildKeep = 'گوشی را یک دقیقه به اینترنت وصل نگه دارید تا تغییری که والد داده به آن برسد.'
        ShowDev = 'نمایان کردن گزینه‌های توسعه‌دهنده/تهیه‌کننده (Developer options) (تا یک بار این کار را نکنید پنهان است): {0}'
        UsbDbg = 'روشن کردن اشکال‌زدایی USB (USB debugging): {0}'
        NotAllowed = 'اگر گوشی گفت این کار مجاز نیست یا کلید خاکستری است، مرحلهٔ ۱ هنوز به گوشی نرسیده: کمی صبر کنید و دوباره تلاش کنید.'
        Pin = 'در نسخه‌های جدید اندروید ممکن است گوشی رمز کنترل والدین را بخواهد.'
        After = 'گزینه‌های توسعه‌دهنده/تهیه‌کننده به کودک اجازه می‌دهد محدودیت زمان استفاده را از طریق کامپیوتر دور بزند. بسیاری از والدین پس از پایان کار، این تنظیم را دوباره در برنامهٔ والدین خاموش می‌کنند.'
        Tip = 'نکته: اگر منویی را پیدا نکردید، تنظیمات (Settings) را باز کنید و از کادر جست‌وجوی بالای صفحه استفاده کنید.'
        Pc = @(
            'برنامهٔ کنار ساعت (آیکون گوشی) را در حال اجرا نگه دارید.',
            'گوشی را با کابل «داده» وصل کنید (کابل فقط‌شارژ کار نمی‌کند) و قفل گوشی را باز کنید.',
            'تا یک دقیقه صبر کنید. تا زمانی که برنامه منتظر شماست، آیکون نارنجی می‌شود.',
            'روی گوشی، در پنجرهٔ «Allow USB debugging?» (اشکال‌زدایی USB مجاز شود؟) روی «Allow» (اجازه) بزنید و گزینهٔ «Always allow from this computer» را علامت بزنید.',
            'پنجرهٔ نمایش گوشی خودش باز می‌شود و آیکون سبز می‌شود. اگر نشد، روی آیکون راست‌کلیک کنید > «Open mirror now».',
            'هنوز مشکل دارید؟ روی آیکون راست‌کلیک کنید > «Create diagnostic report».'
        )
        Apps = @{
            familylink = 'Google Family Link'
            msfamily = 'Microsoft Family Safety'
            builtin = 'کنترل والدین داخلی اندروید (تنظیمات، پین)'
            qustodio = 'Qustodio'
            norton = 'Norton Family'
            other = 'سایر / مطمئن نیستم'
        }
        Parent = @{
            familylink = @(
                'برنامهٔ Family Link را باز کنید و روی کودک خود بزنید (یا در هر مرورگر به familylink.google.com بروید و کودک را انتخاب کنید).',
                '«Controls» (کنترل‌ها) را باز کنید و تا دستگاه کودک (در فهرست دستگاه‌های واردشده) پایین بروید.',
                'تنظیمات آن دستگاه را باز کنید و «Developer options» (گزینه‌های توسعه‌دهنده/تهیه‌کننده) را روشن کنید.',
                'نام منوها با نسخهٔ برنامه تغییر می‌کند: دنبال عبارت «Developer options» یا «developer» بگردید.',
                'گوشی کودک باید روشن، آنلاین و به‌تازگی استفاده‌شده باشد تا تغییر به آن برسد.'
            )
            builtin = @(
                'روی گوشی والد کاری لازم نیست: در کنترل والدین داخلی اندروید (تنظیمات > Parental Controls، اندروید ۱۶ و بالاتر) والد هنگام درخواست، پین را روی گوشی کودک وارد می‌کند.'
            )
            msfamily = @(
                'برنامهٔ Microsoft Family Safety (یا account.microsoft.com/family) را باز کنید، کودک و سپس دستگاه و مجوزهای او را انتخاب کنید.',
                'دنبال تنظیمی بگردید که تغییر تنظیمات دستگاه، «Developer options» یا اشکال‌زدایی USB را مجاز کند.',
                'تأیید نشده: مستندات عمومی چنین کلیدی پیدا نکردم. اگر نبود، برای این راه‌اندازی یک‌باره حفاظت را روی گوشی کودک موقتاً متوقف کنید و بعد دوباره روشن کنید.'
            )
            qustodio = @(
                'برنامهٔ والد Qustodio یا پورتال خانواده را باز کنید و کودک و دستگاه را انتخاب کنید.',
                'دنبال قانونی دربارهٔ تنظیمات دستگاه، «Developer options» یا اشکال‌زدایی USB بگردید.',
                'برای این برنامه تأیید نشده. اگر نبود، حفاظت را موقتاً روی آن دستگاه غیرفعال کنید و بعد دوباره فعال کنید.'
            )
            norton = @(
                'برنامهٔ والد Norton Family یا پورتال آن را باز کنید و کودک و دستگاه را انتخاب کنید.',
                'دنبال قانونی دربارهٔ تنظیمات دستگاه، «Developer options» یا اشکال‌زدایی USB بگردید.',
                'برای این برنامه تأیید نشده. اگر نبود، حفاظت را موقتاً روی آن دستگاه غیرفعال کنید و بعد دوباره فعال کنید.'
            )
            other = @(
                'برنامهٔ کنترل والدینی را که روی گوشی والد دارید باز کنید و دستگاه کودک را انتخاب کنید.',
                'دنبال تنظیمی با نام «Developer options»، «USB debugging» یا «اجازهٔ تغییر تنظیمات» بگردید و آن را مجاز کنید.',
                'اگر برنامه چنین تنظیمی ندارد، راهنمای آن را ببینید یا برای این راه‌اندازی یک‌باره حفاظت را متوقف کنید.'
            )
        }
        Brands = @{
            samsung = @{
                Name = 'Samsung Galaxy'
                Show = 'تنظیمات (Settings) > درباره تلفن (About phone) > اطلاعات نرم‌افزار (Software information). هفت بار روی «شماره ساخت (Build number)» ضربه بزنید و سپس رمز یا پین گوشی را وارد کنید. پیام «Developer mode has been turned on» یعنی موفق بود.'
                Dev = 'تنظیمات > پایین‌ترین قسمت > گزینه‌های توسعه‌دهنده/تهیه‌کننده (Developer options). مطمئن شوید کلید بالای صفحه روشن است. در بخش «اشکال‌زدایی (Debugging)» کلید «اشکال‌زدایی USB (USB debugging)» را روشن کنید و روی تأیید (OK) بزنید.'
                Extra = 'پنجره‌ای نیامد؟ نوار اعلان را پایین بکشید، روی «Charging this device via USB» بزنید و «Transferring files» (انتقال فایل) را انتخاب کنید. همچنین Auto Blocker را در تنظیمات > امنیت و حریم خصوصی (Security and privacy) خاموش کنید؛ آن اشکال‌زدایی USB را مسدود می‌کند.'
            }
            pixel = @{
                Name = 'Google Pixel / اندروید خالص'
                Show = 'تنظیمات (Settings) > درباره تلفن (About phone). هفت بار روی «شماره ساخت (Build number)» ضربه بزنید و سپس پین گوشی را وارد کنید.'
                Dev = 'تنظیمات > سیستم (System) > گزینه‌های توسعه‌دهنده/تهیه‌کننده (Developer options). مطمئن شوید کلید بالای صفحه روشن است. در بخش «اشکال‌زدایی (Debugging)» کلید «اشکال‌زدایی USB (USB debugging)» را روشن کنید و روی تأیید (OK) بزنید.'
                Extra = 'پنجره‌ای نیامد؟ نوار اعلان را پایین بکشید، روی «Charging this device via USB» بزنید و «File transfer» (انتقال فایل) را انتخاب کنید.'
            }
            xiaomi = @{
                Name = 'Xiaomi / Redmi / POCO'
                Show = 'تنظیمات (Settings) > درباره تلفن (About phone). هفت بار روی «OS version» (یا «MIUI version») ضربه بزنید.'
                Dev = 'تنظیمات > تنظیمات اضافی (Additional settings) > گزینه‌های توسعه‌دهنده/تهیه‌کننده (Developer options). مطمئن شوید کلید بالای صفحه روشن است. در بخش «اشکال‌زدایی (Debugging)» کلید «اشکال‌زدایی USB (USB debugging)» را روشن کنید و روی تأیید (OK) بزنید. (برای کنترل گوشی از کامپیوتر، «USB debugging (Security settings)» را هم روشن کنید.)'
                Extra = 'پنجره‌ای نیامد؟ نوار اعلان را پایین بکشید > USB > «File transfer» (انتقال فایل).'
            }
            other = @{
                Name = 'سایر گوشی‌های اندروید'
                Show = 'تنظیمات (Settings) > درباره تلفن (About phone) (گاهی زیر «Software information»). هفت بار روی «شماره ساخت (Build number)» ضربه بزنید.'
                Dev = 'تنظیمات > گزینه‌های توسعه‌دهنده/تهیه‌کننده (Developer options) (یا سیستم > Developer options). مطمئن شوید کلید بالای صفحه روشن است، سپس «اشکال‌زدایی USB (USB debugging)» (معمولاً در بخش Debugging) را روشن کنید.'
                Extra = 'پنجره‌ای نیامد؟ نوار اعلان > USB > «File transfer» (انتقال فایل).'
            }
        }
    }
}
