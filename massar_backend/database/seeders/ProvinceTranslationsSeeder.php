<?php

namespace Database\Seeders;

use App\Models\Province;
use Illuminate\Database\Seeder;

/**
 * English names and descriptions for Syria's 14 governorates, and an Arabic
 * description for the ones that only had the short placeholder the
 * OpenStreetMap import writes.
 *
 * Safe to run again: it fills empty English fields and replaces only the
 * placeholder Arabic text, so what an admin wrote on the dashboard stays.
 *
 *   php artisan db:seed --class=ProvinceTranslationsSeeder
 */
class ProvinceTranslationsSeeder extends Seeder
{
    /** Arabic name => [English name, English description, Arabic description]. */
    public const PROVINCES = [
        'دمشق' => [
            'Damascus',
            'Damascus grew up on the banks of the Barada river thousands of years ago and is one of the oldest continuously inhabited cities in the world. It reached its height as the capital of the Umayyad Caliphate, whose Great Mosque still stands at the heart of the walled Old City, a UNESCO World Heritage site. Today it is the capital of Syria, known for its covered souqs, old Damascene houses and lively food scene.',
            null,
        ],
        'حلب' => [
            'Aleppo',
            'Aleppo, "al-Shahba", is one of the oldest continuously inhabited cities in the world, crowned by its great medieval citadel. It flourished as the capital of the Hamdanid state under Sayf al-Dawla and later as a key stop on the Silk Road, famous for its long covered souqs. It remains the economic capital of northern Syria and is celebrated for its rich cuisine.',
            null,
        ],
        'حمص' => [
            'Homs',
            'Homs, ancient Emesa, lies in a fertile plain on the Orontes river in the centre of Syria. Under Rome it was a prominent city whose priestly family gave the empire Julia Domna and later emperors. Its central position makes it a crossroads between the interior and the coast, and it is home to the Khalid ibn al-Walid Mosque.',
            null,
        ],
        'القنيطرة' => [
            'Quneitra',
            'Quneitra lies on the Golan Heights in the far south-west of Syria. For centuries it was a stop on the caravan road between Damascus and Palestine, and it grew into an administrative centre in the late Ottoman period. The old town was largely destroyed in 1974 and its ruins remain a symbol of steadfastness for Syrians.',
            null,
        ],
        'ريف دمشق' => [
            'Rif Dimashq',
            'Rif Dimashq is the governorate that surrounds the capital, from the orchards of the Ghouta to the Qalamoun mountains. It includes Maaloula, one of the last places where Western Aramaic is still spoken, and the monasteries of Saidnaya. The cool summer resorts of Zabadani and Bloudan make it a favourite weekend escape from Damascus.',
            'تحيط محافظة ريف دمشق بالعاصمة من بساتين الغوطة إلى جبال القلمون. وتضمّ معلولا، إحدى آخر البلدات التي ما زالت تتحدث الآرامية، وأديرة صيدنايا العريقة. وتجعل منها مصايف الزبداني وبلودان بنسيمها العليل وجهةً مفضّلة لعطلات أهل دمشق.',
        ],
        'إدلب' => [
            'Idlib',
            'Idlib governorate in north-western Syria is a land of olive groves, figs and fertile red soil. It holds the remains of ancient Ebla, a major kingdom of the third millennium BC, and many of the "Dead Cities", Byzantine-era villages listed by UNESCO. Its towns are known for olive oil and traditional sweets.',
            'تقع محافظة إدلب في الشمال الغربي من سوريا، وتشتهر ببساتين الزيتون والتين وتربتها الحمراء الخصبة. وتضمّ آثار مملكة إيبلا العظيمة التي ازدهرت في الألف الثالث قبل الميلاد، والكثير من «المدن المنسية» البيزنطية المدرجة على قائمة اليونسكو. وتُعرف بلداتها بزيت الزيتون والحلويات التقليدية.',
        ],
        'اللاذقية' => [
            'Latakia',
            'Latakia is Syria\'s main port on the Mediterranean, with long beaches and a busy seafront. Nearby lies Ugarit, where one of the world\'s earliest alphabets was discovered, and the green mountains of Kassab and Slinfah offer cool summer air. It is a popular destination for seafood and coastal holidays.',
            'اللاذقية هي الميناء الرئيسي لسوريا على البحر المتوسط، بشواطئها الممتدة وكورنيشها النابض بالحياة. وبالقرب منها تقع أوغاريت حيث اكتُشفت إحدى أقدم الأبجديات في العالم، فيما تمنح جبال كسب وصلنفة الخضراء نسيماً منعشاً صيفاً. وهي وجهة محبّبة للمأكولات البحرية والعطلات الساحلية.',
        ],
        'طرطوس' => [
            'Tartus',
            'Tartus is a coastal city whose old quarter keeps a Crusader-era cathedral, now a museum. Off its shore lies Arwad, the only inhabited island in Syria, a short boat ride away, while the Phoenician site of Amrit and the tower of Safita are close by. Fresh fish, quiet beaches and green hills make it a relaxed place to stay.',
            'طرطوس مدينة ساحلية تحتفظ في حيّها القديم بكاتدرائية تعود إلى عصر الفرنجة صارت اليوم متحفاً. وقبالة شاطئها تقع جزيرة أرواد، الجزيرة الوحيدة المأهولة في سوريا، على بُعد رحلة قصيرة بالقارب، وبالقرب منها موقع عمريت الفينيقي وبرج صافيتا. وتجعل منها الأسماك الطازجة والشواطئ الهادئة والتلال الخضراء مكاناً مريحاً للإقامة.',
        ],
        'حماة' => [
            'Hama',
            'Hama sits on the Orontes river and is famous for its giant wooden water wheels, the norias, which have turned for centuries. Close by are the colonnaded Roman city of Apamea and the Byzantine palace of Qasr Ibn Wardan. The city is also known for halawet el-jibn, its sweet cheese pastry.',
            'تقع حماة على ضفاف نهر العاصي، وتشتهر بنواعيرها الخشبية العملاقة التي تدور منذ قرون. وبالقرب منها مدينة أفاميا الرومانية بشارعها المعمّد الطويل، وقصر ابن وردان البيزنطي. وتُعرف المدينة أيضاً بحلاوة الجبن الشهيرة.',
        ],
        'درعا' => [
            'Daraa',
            'Daraa is the heart of the Hauran plain in southern Syria, long known as a granary for its wheat. Its best-known site is Bosra, a UNESCO-listed town of black basalt with one of the best-preserved Roman theatres in the world. Traditional Hauran houses and generous hospitality are part of its character.',
            'درعا قلب سهل حوران في جنوب سوريا، المعروف منذ القدم بخيراته من القمح. وأشهر معالمها مدينة بصرى المدرجة على قائمة اليونسكو، بحجارتها البازلتية السوداء ومسرحها الروماني الذي يُعدّ من أفضل المسارح الرومانية حفظاً في العالم. وتمثّل البيوت الحورانية التقليدية والكرم الأصيل جزءاً من طابعها.',
        ],
        'السويداء' => [
            'As-Suwayda',
            'As-Suwayda lies on the slopes of Jabal al-Arab in southern Syria, built largely from dark basalt stone. The region is rich in Roman and Nabataean remains, including Shahba, ancient Philippopolis, the birthplace of the emperor Philip the Arab, and the temples of Qanawat. Its orchards are known for grapes and apples.',
            'تقع السويداء على سفوح جبل العرب في جنوب سوريا، وقد بُنيت في معظمها من الحجر البازلتي الداكن. وتزخر المنطقة بالآثار الرومانية والنبطية، ومنها شهبا (فيليبوبوليس القديمة) مسقط رأس الإمبراطور فيليب العربي، ومعابد قنوات. وتشتهر بساتينها بالعنب والتفاح.',
        ],
        'الرقة' => [
            'Raqqa',
            'Raqqa stands on the Euphrates and was the summer capital of the Abbasid caliph Harun al-Rashid. Nearby are the castle of Qal\'at Ja\'bar on the shore of Lake Assad and the ruined Byzantine pilgrimage city of Rasafa. The river plain around it is farmed for cotton and wheat.',
            'تقع الرقة على ضفاف نهر الفرات، وكانت العاصمة الصيفية للخليفة العباسي هارون الرشيد. وبالقرب منها قلعة جعبر المطلّة على بحيرة الأسد، وأطلال مدينة الرصافة البيزنطية التي كانت مقصداً للحجاج. ويُزرع سهلها النهري بالقطن والقمح.',
        ],
        'دير الزور' => [
            'Deir ez-Zor',
            'Deir ez-Zor is the largest city of eastern Syria, spread along the Euphrates. The governorate holds some of the region\'s greatest archaeological sites, such as Mari, a Bronze Age city-state, and Dura-Europos. Farming along the river and the oil fields of the desert shape its economy.',
            'دير الزور كبرى مدن الشرق السوري، تمتد على ضفاف نهر الفرات. وتضمّ المحافظة بعضاً من أهم المواقع الأثرية في المنطقة، مثل ماري، المملكة المدينة من العصر البرونزي، ودورا أوروبوس. ويقوم اقتصادها على الزراعة على ضفاف النهر وحقول النفط في البادية.',
        ],
        'الحسكة' => [
            'Al-Hasakah',
            'Al-Hasakah lies in the Jazira region of north-eastern Syria, watered by the Khabur river. Its wide plains are among the country\'s main sources of wheat and cotton, and its ancient mounds, such as Tell Halaf and Tell Brak, go back thousands of years. Qamishli, its largest city, is a lively trading town.',
            'تقع الحسكة في منطقة الجزيرة شمال شرق سوريا، ويرويها نهر الخابور. وتُعدّ سهولها الواسعة من أهم مصادر القمح والقطن في البلاد، وتعود تلالها الأثرية مثل تل حلف وتل براك إلى آلاف السنين. والقامشلي، كبرى مدنها، مدينة تجارية نابضة بالحياة.',
        ],
    ];

    public function run(): void
    {
        foreach (Province::all() as $province) {
            $entry = self::PROVINCES[self::normalize($province->name)] ?? null;
            if (! $entry) {
                continue;
            }
            [$nameEn, $descriptionEn, $descriptionAr] = $entry;

            $data = [];
            if (blank($province->name_en)) {
                $data['name_en'] = $nameEn;
            }
            if (blank($province->description_en)) {
                $data['description_en'] = $descriptionEn;
            }
            if ($descriptionAr !== null && self::isPlaceholder((string) $province->description)) {
                $data['description'] = $descriptionAr;
            }

            if ($data) {
                $province->update($data);
            }
        }
    }

    /** The short text `places:import-osm` writes for a new governorate. */
    public static function isPlaceholder(string $description): bool
    {
        return trim($description) === ''
            || (str_starts_with($description, 'محافظة ') && str_ends_with(trim($description), 'Syria.'));
    }

    private static function normalize(string $name): string
    {
        $name = trim($name);

        return str_replace(['أ', 'إ', 'آ'], 'ا', $name) === str_replace(['أ', 'إ', 'آ'], 'ا', 'ادلب')
            ? 'إدلب'
            : $name;
    }
}
