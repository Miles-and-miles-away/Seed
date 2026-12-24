"""Generates data/app/energy_behaviors.json from RESEARCH_ENERGY.md sections 3-5.

Every kwh_per_unit is the value in that document's section 4 table and every
preset quantity is from its section 5 table. Source name, url and quote are
transcribed from its sections 1 and 3.

The one access date applied to every citation (ACC) is the date
RESEARCH_ENERGY.md states for all of its sections 1 and 3 sources. That makes
it correct only for citations that genuinely come from those sections, which
is a trap this file fell into once: an earlier draft borrowed two lighting
citations from data/seed/co2_actions_database.json and the blanket ACC
re-stamped them, asserting a live verification that never happened. If you
add a source, it must come from the research doc, or it needs its own real
access date. Entries with no citable primary ship sources=[] and say so in
their calculation_notes -- that is the honest state, not a gap to paper over.

Every behaviour carries notes_ja and notes_es beside notes, plus notes_sha, the
sha256 hex of notes when they were translated; the app's i18n test fails when
notes change without a re-translation, and this script refuses to write an
entry missing any of the three.

Run from anywhere:  python3 scripts/generators/build_energy_behaviors.py
"""
import collections
import hashlib
import json
import sys
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parents[2]
PATH = REPO_ROOT / 'data' / 'app' / 'energy_behaviors.json'

EXPECTED_BEHAVIORS = 32

ACC = '2026-08-02'


def S(n, u, q, accessed=ACC):
    return {'name': n, 'url': u, 'quote': q, 'accessed': accessed}


EPA = S(
    'US EPA WaterSense (showerheads)',
    'https://www.epa.gov/watersense/showerheads',
    'Did you know that standard showerheads use 2.5 gallons of water per '
    'minute (gpm)? Water-saving showerheads that earn the WaterSense label '
    'must demonstrate that they use no more than 2.0 gpm.')
TOTO = S(
    'TOTO CSR (shower water use)',
    'https://jp.toto.com/company/csr/csractivity/usefulinformation/'
    'use_shower/',
    '現在TOTOが販売しているコンフォートウエーブシャワーの湯量は1分間に6.5Ｌ')
SAP = S(
    'UK SAP 10.1 Appendix J and Table J1',
    'https://www.cibse.org/media/jmomfdzb/sap-10-1-specification.pdf',
    'Table J1: Cold water temperatures (°C)')
BRE = S(
    'BRE Technical Paper STP09/B07 (GASTEC-at-CRE tests for DECC)',
    'https://bregroup.com/documents/d/bre-group/stp09-b07_dhw_boiler_tests_2009',
    'ηDHW = heat content of the useful hot water drawn ... heat in fuel '
    'consumption (net basis)')
HPTCJ = S(
    'Heat Pump & Thermal Storage Technology Center of Japan',
    'https://www.hptcj.or.jp/e/learning/tabid/370/Default.aspx',
    'Eco Cute has improved its efficiency to COP = 5.1 in the recent model')
SUIDO = S(
    '東京都水道局',
    'https://www.waterworks.metro.tokyo.lg.jp/kurashi/shiyou/jouzu',
    '残り湯は、使用状態によって異なりますが、一般家庭では、約180リットルの量があります')
_WHICH_U = (
    'https://www.which.co.uk/news/article/which-research-reveals-how-little-'
    'water-dishwashers-use-compared-to-hand-washing-aUDng9Y2iK8E'
)
WHICH_DW = S(
    'Which? UK (dishwashers vs hand washing, 01 Sept 2026)',
    _WHICH_U,
    'Dishwashers on average use around 1.12kWh of energy per wash',
    accessed='2026-11-23')
_WM_N = 'Bosch WNA14400GR, 9 kg, EN50229 programme table'
_WM_U = 'https://media3.bosch-home.com/Documents/9001533128_A.pdf'
# One row per entry. A single shared quote made the 20 C and 40 C entries
# cite a table row reading 1,700 kWh (red-team finding, 2026-08-29).
BOSCH_WM_20 = S(
    _WM_N, _WM_U, 'Βαμβακερά (Cottons) 20 °C 9,0 0,350 89,0 3:02')
BOSCH_WM_40 = S(
    _WM_N, _WM_U, 'Βαμβακερά (Cottons) 40 °C 9,0 1,300 89,0 3:48')
BOSCH_WM_60 = S(
    _WM_N, _WM_U, 'Βαμβακερά (Cottons) 60 °C 9,0 1,700 89,0 3:03')
BOSCH_DRY_C = S(
    'Bosch WTM8327SZA condenser dryer, 8 kg',
    'https://media3.bosch-home.com/Documents/specsheet/en-ZA/WTM8327SZA.pdf',
    'Energy consumption of the standard cotton programme at full load '
    '4.63 kWh and energy consumption of the standard cotton programme '
    'at half load 2.61 kWh')
BOSCH_DRY_HP = S(
    'Bosch WQG24509GB heat-pump dryer, 9 kg',
    'https://media3.bosch-home.com/Documents/specsheet/en-GB/WQG24509GB.pdf',
    'Energy consumption electric dryer, full load - NEW (2010/30/EC): '
    '2.05 kWh')
BOSCH_DW = S(
    'Bosch SMS67MW00G dishwasher, 14 place settings',
    'https://media3.bosch-home.com/Documents/specsheet/en-GB/SMS67MW00G.pdf',
    'Energy Consumption for 100 cycles Eco Programme: 85 kWh')
_METI_AC_N = '資源エネルギー庁 省エネポータルサイト (空調)'
_METI_AC_U = (
    'https://www.enecho.meti.go.jp/category/saving_and_new/saving/general/'
    'howto/airconditioning/index.html'
)
METI_AC_COOL = S(
    _METI_AC_N, _METI_AC_U,
    '冷房期間中にエアコン（2.5kW）の使用を1日1時間短縮した場合 年間で電気 '
    '25.38 kWh の省エネ ... 東京をモデルとした木造南向き住宅を想定'
    '（JIS C 9612:2013）', accessed='2026-11-21')
METI_AC_HEAT = S(
    _METI_AC_N, _METI_AC_U,
    '暖房期間中にエアコン（2.5kW）を1日1時間短縮した場合 年間で電気 '
    '35.68 kWh の省エネ ... 東京をモデルとした木造南向き住宅を想定'
    '（JIS C 9612:2013）', accessed='2026-11-21')
METI_BASIS = S(
    '資源エネルギー庁 省エネポータルサイト (算出根拠)',
    'https://www.enecho.meti.go.jp/category/saving_and_new/saving/general/'
    'howto/index.html#konkyo',
    '暖房期間 5.5か月（10月28日〜4月14日）169日 ... '
    '冷房期間 3.6か月（6月2日〜9月21日）112日', accessed='2026-11-23')
PANA_AC = S(
    'Panasonic CS-227VB 仕様',
    'https://panasonic.jp/aircon/housing/p-db/CS-227VBS_spec.html',
    '消費電力 Min 135W 定格 435W Max 700W ... '
    '消費電力 Min 125W 定格 455W Max 970W', accessed='2026-12-10')
PANA_FAN = S(
    'Panasonic F-CV339 仕様',
    'https://panasonic.jp/fan/products/F-CV339/spec.html',
    '消費電力 [ノッチ 8(強)] 50/60Hz:22W',
    accessed='2026-08-30')
OCWR = S(
    'Office of Congressional Workplace Rights (US)',
    'https://www.ocwr.gov/publications/fast-facts/portable-space-heaters/',
    'Average electric space heaters range from 400-1,500 watts.')
METRO = S(
    'メトロ電気工業 (kotatsu 標準平均消費電力量 test method)',
    'https://www.kotatsu.metro-co.com/our-kotatsu/',
    'こたつ：電気代及び標準平均消費電力量は、室温20℃で厚さ約５cmの綿のふとんを使用し、'
    '人が入らない状態で５時間運転した時の１時間あたりの平均値です。')
SUNDRUG_KOTATSU = S(
    'サンドラッグ (メトロ電気工業 MHU-601ET(DKB)L kotatsu heater listing)',
    'https://sundrug-online.com/en/products/4948309102581',
    '１時間あたりの標準消費電力量：（強）約180Wh／（弱）約70Wh',
    accessed='2026-12-11')
ENECHANGE = S(
    'enechange (Yamazen electric blanket per-setting measurements)',
    'https://enechange.jp/articles/cost-electric-blanket',
    '強（約53度） 約35Wh 適温（約33度） 約22Wh 弱（約21度） 約13Wh')
KETTLE = S(
    'Murray, Liao, Stankovic & Stankovic (Strathclyde), EEDAL 2015',
    'https://strathprints.strath.ac.uk/55059/1/Murray_etal_EEDAL2015_How_'
    'make_efficient_use_kettles_understanding_usage_patterns.pdf',
    'most kettles are around 80-90% efficient (efficiency is decreased due to '
    'heat dissipation and transference to the body of the kettle)')
_FRONTIER_N = (
    'Frontier Energy, Residential Cooktop Performance and Energy '
    'Comparison Study, Report #501318071-R0 (July 2019)'
)
_FRONTIER_U = (
    'https://cao-94612.s3.amazonaws.com/documents/'
    'Induction-Range-Final-Report-July-2019.pdf'
)
FRONTIER_IH = S(
    _FRONTIER_N, _FRONTIER_U,
    'Efficiency 85.20% 86.10% 83.00%')
FRONTIER_GAS = S(
    _FRONTIER_N, _FRONTIER_U,
    'The efficiency of the gas burner for the 12 pounds of water '
    'heat-up test was just 32%')
# Re-fetched and read 2026-08-29 to settle the regulation number, so it
# carries that date rather than the research pass's.
EU_OVEN = S(
    'Commission Regulation (EU) No 66/2014, Annex II '
    '(ecodesign requirements for domestic ovens, hobs and range hoods)',
    'https://webgate.ec.europa.eu/reqs2/public/v2/requirement/auxi/eu/'
    '32014R0066_energcook_annex_2.pdf',
    'SECelectric cavity = 0,0042 × V + 0,55 (in kWh)',
    '2026-08-29')
RICE = S(
    '一般財団法人 家電製品協会 (省エネルギーセンター実測値)',
    'https://seihinjyoho.go.jp/frontguide/pdf/'
    'guide_rice_cooker_2022.pdf?update=22113',
    '炊飯ジャー：IH5.5合以上8合未満平均消費電力量（炊飯時158Wh/回 保温時16.5Wh/h）')
# Dated by the archived copy actually checked, not by ACC.
BULBS = S(
    '1000Bulbs.com, Philips 455576 LED A19 listing',
    'https://www.1000bulbs.com/product/137759/PLT-10001.html',
    'LED - 8.5 Watt - A19 - 60 Watt Equal 800 Lumens ... Designed to replace '
    '60-watt standard incandescent bulbs', accessed='2026-11-23')
APPLE_MBA = S(
    'Apple MacBook Air (13-inch) tech specs',
    'https://www.apple.com/macbook-air/specs/',
    'Built-in 53.8‐watt‐hour lithium‐polymer battery', accessed='2026-12-10')
IFIXIT = S(
    'iFixit iPhone 15 battery',
    'https://www.ifixit.com/products/iphone-15-battery',
    '12.98 Wh')
METI_TV = S(
    '資源エネルギー庁 省エネポータルサイト (娯楽)',
    'https://www.enecho.meti.go.jp/category/saving_and_new/saving/general/'
    'howto/entertainment/index.html',
    '1日1時間テレビ（50V型）を見る時間を減らした場合 年間で電気28.87kWhの省エネ')
METI_LAPTOP = S(
    METI_TV['name'], METI_TV['url'],
    '1日1時間利用時間を短縮した場合 ... ノート型の場合 年間で電気 5.48 kWh の省エネ')
# The two dashes below are U+2013 because LBNL writes them that way; a
# quote that is not character-for-character the source is not a quote.
LBNL = S(
    'Lawrence Berkeley National Laboratory, Standby Power',
    'https://standby.lbl.gov/',
    'Most products draw relatively little standby power – less than 0.5 watts '
    '– but they still add up.')

def P(pid, en, ja, es, units):
    return {'id': pid, 'name_en': en, 'name_ja': ja, 'name_es': es, 'units': units}

SHOWER_PRESETS = [
    P('quick_5min', 'A quick shower (5 min)', 'さっとシャワー（5分）',
      'Ducha rápida (5 min)', 5),
    P('typical_10min', 'A typical shower (10 min)', 'ふつうのシャワー（10分）',
      'Ducha normal (10 min)', 10),
    P('long_20min', 'A long shower (20 min)', '長めのシャワー（20分）',
      'Ducha larga (20 min)', 20),
]
BATH_PRESETS = [
    P('full_180l', 'A full bath (~180 L)', 'たっぷりの湯量（約180L）',
      'Baño lleno (~180 L)', 1.0),
    P('shallow_150l', 'A shallow bath (~150 L)', '浅めの湯量（約150L）',
      'Baño poco profundo (~150 L)', 0.83),
]
ONE_LOAD = [P('one_load', '1 load', '1回', '1 carga', 1)]
ONE_CYCLE_DW = [P('one_cycle', '1 cycle (14 place settings)', '1回（食器14人分）',
                  '1 ciclo (14 servicios)', 1)]
BOIL_PRESETS = [
    P('one_litre', '1 litre', '1リットル', '1 litro', 1),
    P('one_mug', 'A mug (0.3 L)', 'マグカップ1杯（0.3L）', 'Una taza (0,3 L)', 0.3),
]
EVENING_4H = [P('evening_4h', 'An evening (4 h)', '夜に4時間', 'Una tarde (4 h)', 4)]
ONE_HOUR = [P('one_hour', '1 hour', '1時間', '1 hora', 1)]
EVENING_3H = P('evening_3h', 'An evening (3 h)', '夜に3時間', 'Una tarde (3 h)', 3)
EVENING_5H = P('evening_5h', 'An evening (5 h)', '夜に5時間', 'Una tarde (5 h)', 5)

BEHAVIORS = [
 # ---- hot_water ----
 dict(id='shower_electric', group='hot_water', carrier='electricity', unit='minute',
      kwh=0.248111, en='Shower (electric hot water)', ja='シャワー（電気給湯）',
      es='Ducha (agua caliente eléctrica)', conf='medium_high', presets=SHOWER_PRESETS,
      sources=[EPA, TOTO, SAP],
      notes=(
          "7.844784 L/min is the mean of three flows: TOTO's current 6.5 L/min "
          'shower, the 2.0 gpm WaterSense maximum (7.570824 L/min) and the 2.5 '
          'gpm US standard showerhead (9.463529 L/min). Heating 1 L by 27.2 K '
          '(delivered at 40 C from a 12.8 C annual-mean mains inlet, SAP 10.1) '
          'takes 0.03162756 kWh, so the thermal load is 0.248111 kWh/min. It '
          'ships directly because resistance electric water heating is ~100% '
          'efficient.'),
      notes_ja=(
          '7.844784 L/分は3つの流量の平均です：TOTOが現在販売し'
          'ているシャワーの6.5 L/分、WaterSenseの上限である2.'
          '0 gpm（7.570824 L/分）、米国の標準的なシャワーヘッド'
          'の2.5 gpm（9.463529 L/分）。1 Lを27.2 K加'
          '熱する（年平均12.8°Cの水道水を40°Cで出湯、SAP 10.1'
          '）には0.03162756 kWhが必要なので、熱負荷は0.2481'
          '11 kWh/分です。電気抵抗式の給湯は効率がほぼ100%なので、こ'
          'の値をそのまま採用しています。'),
      notes_es=(
          '7,844784 L/min es la media de tres caudales: la ducha actual de TOTO, '
          'de 6,5 L/min; el máximo de WaterSense, 2,0 gpm (7,570824 L/min), y la '
          'alcachofa estándar de EE. UU., 2,5 gpm (9,463529 L/min). Elevar 27,2 '
          'K la temperatura de 1 L (agua que sale a 40 °C a partir de agua de '
          'red a 12,8 °C de media anual, SAP 10.1) requiere 0,03162756 kWh, así '
          'que la carga térmica es de 0,248111 kWh/min. Se usa tal cual porque '
          'calentar agua con una resistencia eléctrica tiene una eficiencia de '
          '~100%.'),
      notes_sha='30548696591344aea1e8d668ed44ee296d9f26e2872f1aafd09ce1c16056bab8'),
 dict(id='shower_heatpump', group='hot_water', carrier='electricity', unit='minute',
      kwh=0.057700, en='Shower (heat-pump hot water)', ja='シャワー（ヒートポンプ給湯）',
      es='Ducha (agua caliente con bomba de calor)', conf='medium', presets=SHOWER_PRESETS,
      sources=[EPA, TOTO, SAP, HPTCJ],
      notes=(
          'The 0.248111 kWh/min thermal load divided by a heat-pump COP of 4.3, '
          'the mean of the 3.5 initial and 5.1 recent Eco Cute models. Ships as '
          'its own entry rather than averaged with resistance: they are two '
          'appliances, and an Eco Cute owner knows they own one.'),
      notes_ja=(
          '0.248111 kWh/分の熱負荷を、ヒートポンプのCOP 4.3'
          'で割った値です。このCOPは初期のエコキュート（3.5）と最近の機種'
          '（5.1）の平均です。電気抵抗式と平均せず、独立した項目にしています'
          '。この2つは別の機器で、エコキュートを持っている人は自分でそれが分か'
          'るからです。'),
      notes_es=(
          'La carga térmica de 0,248111 kWh/min dividida entre un COP de bomba '
          'de calor de 4,3, la media de los primeros modelos Eco Cute (3,5) y '
          'los recientes (5,1). Va como entrada propia en lugar de promediarse '
          'con la resistencia: son dos aparatos distintos, y quien tiene un Eco '
          'Cute sabe que lo tiene.'),
      notes_sha='34d06b5fff086765e5dbfbfd3f49969b62835031e613e4d917df95b58ed490f1'),
 dict(id='shower_gas', group='hot_water', carrier='gas', unit='minute',
      kwh=0.328036, en='Shower (gas hot water)', ja='シャワー（ガス給湯）',
      es='Ducha (agua caliente de gas)', conf='medium_high', presets=SHOWER_PRESETS,
      sources=[EPA, TOTO, SAP, BRE],
      notes=(
          'The 0.248111 kWh/min thermal load divided by a gas hot-water '
          'efficiency of 0.756353. BRE STP09/B07 test A (instantaneous '
          'condensing combi, keep-hot off) measured 81.7% and 85.9% net in its '
          'two test schedules. Their mean, 83.8% net, is restated on the Gross '
          'CV basis the gas factor uses: 0.838 x (0.18231 / 0.20199) = 0.756353.'),
      notes_ja=(
          '0.248111 kWh/分の熱負荷を、ガス給湯の効率0.75635'
          '3で割った値です。BRE STP09/B07の試験A（瞬間式の潜熱回'
          '収型コンビボイラー、保温機能オフ）は、2つの試験スケジュールで低位発'
          '熱量基準の81.7%と85.9%を測定しました。その平均の83.8%'
          'を、ガスの係数が用いる高位発熱量（Gross CV）基準に換算し直し'
          'ています：0.838 × (0.18231 / 0.20199) ='
          ' 0.756353。'),
      notes_es=(
          'La carga térmica de 0,248111 kWh/min dividida entre una eficiencia de '
          'agua caliente con gas de 0,756353. La prueba A de BRE STP09/B07 '
          '(caldera mixta instantánea de condensación, con el mantenimiento en '
          'caliente desactivado) midió un 81,7% y un 85,9% sobre el poder '
          'calorífico inferior (PCI) en sus dos programas de ensayo. Su media, '
          'un 83,8% sobre PCI, se recalcula sobre el poder calorífico superior '
          '(PCS, «Gross CV») que usa el factor del gas: 0,838 × (0,18231 / '
          '0,20199) = 0,756353.'),
      notes_sha='fadeb6a78a8e748cc8ed7ad0b1d8c78c302efcabeb1c18b0aab4f50289883908'),
 dict(id='bath_electric', group='hot_water', carrier='electricity', unit='use',
      kwh=5.692960, en='Bath (electric hot water)', ja='入浴（電気給湯）',
      es='Baño (agua caliente eléctrica)', conf='high', presets=BATH_PRESETS,
      sources=[SUIDO, SAP],
      notes=(
          '180 L x 0.03162756 kWh/L = 5.692960 kWh. The largest electric '
          'single-use figure in the dataset; bath_gas is larger still.'),
      notes_ja=(
          '180 L × 0.03162756 kWh/L = 5.69296'
          '0 kWhです。このデータセットで1回あたりの電気の値としては最大で'
          '、「入浴（ガス給湯）」はさらに大きくなります。'),
      notes_es=(
          '180 L × 0,03162756 kWh/L = 5,692960 kWh. Es la mayor cifra eléctrica '
          'por uso del conjunto de datos; «Baño (agua caliente de gas)» es mayor '
          'aún.'),
      notes_sha='3a46fdfd7528568f4b743300b1f52ae6556282e3f6b53d538c44063b671bf177'),
 dict(id='bath_gas', group='hot_water', carrier='gas', unit='use',
      kwh=7.526854, en='Bath (gas hot water)', ja='入浴（ガス給湯）',
      es='Baño (agua caliente de gas)', conf='medium_high', presets=BATH_PRESETS,
      sources=[SUIDO, SAP, BRE],
      notes=(
          '5.692960 kWh thermal / 0.756353, the gross-CV gas hot-water '
          "efficiency. That efficiency is the mean of BRE's 81.7% and 85.9% net "
          'test results (83.8%), restated on a gross basis.'),
      notes_ja=(
          '熱量5.692960 kWh ÷ 高位発熱量基準のガス給湯効率0.7'
          '56353です。この効率は、BREの試験結果である低位発熱量基準の8'
          '1.7%と85.9%の平均（83.8%）を、高位発熱量基準に換算し直'
          'したものです。'),
      notes_es=(
          '5,692960 kWh térmicos / 0,756353, la eficiencia de agua caliente con '
          'gas sobre el poder calorífico superior. Esa eficiencia es la media de '
          'los resultados de BRE del 81,7% y el 85,9% sobre el poder calorífico '
          'inferior (83,8%), recalculada sobre el superior.'),
      notes_sha='0460da88c1f62129fb7306dd3c8739c6dcf6a94c28548c5b988d72df2fbe9c3c'),
 # ---- dishes ----
 dict(id='dishwasher_eco', group='dishes', carrier='electricity', unit='use',
      kwh=0.85, en='Dishwasher, eco programme', ja='食洗機（エコ）',
      es='Lavavajillas, programa eco', conf='high', presets=ONE_CYCLE_DW,
      sources=[BOSCH_DW],
      notes=(
          '85 kWh per 100 eco cycles = 0.85 kWh/cycle, 14 place settings. Eco is '
          '~24% below the Which? average of 1.12 kWh per wash and takes 3h15, so '
          'both ship as a real behaviour choice.'),
      notes_ja=(
          'エコ運転100回あたり85 kWh = 1回あたり0.85 kWh、'
          '食器14人分です。エコはWhich?の1回あたり平均1.12 kWh'
          'より約24%少ない一方で3時間15分かかるため、実際の行動の選択肢と'
          'して両方を載せています。'),
      notes_es=(
          '85 kWh por cada 100 ciclos eco = 0,85 kWh/ciclo, 14 servicios. El '
          'programa eco gasta ~24% menos que la media de Which? de 1,12 kWh por '
          'lavado y dura 3 h 15 min, así que ambos se incluyen como una elección '
          'real de hábito.'),
      notes_sha='974cfc3fc06dd84a679665785f2c882f8a1838f7db5843e01a04834268799f7e'),
 dict(id='dishwasher_normal', group='dishes', carrier='electricity', unit='use',
      kwh=1.12, en='Dishwasher, normal programme', ja='食洗機（標準）',
      es='Lavavajillas, programa normal', conf='high', presets=ONE_CYCLE_DW,
      sources=[WHICH_DW],
      notes=(
          'Which? states that dishwashers use around 1.12 kWh per wash on '
          'average. The source does not state the programme or the load, so the '
          'comparison with the 14-place-setting eco figure is approximate.'),
      notes_ja=(
          'Which?によると、食洗機は1回の洗浄で平均約1.12 kWhを使'
          'います。出典はコースも食器の量も示していないため、食器14人分のエコ'
          'の値との比較はおおよそのものです。'),
      notes_es=(
          'Según Which?, los lavavajillas usan de media unos 1,12 kWh por '
          'lavado. La fuente no indica el programa ni la carga, así que la '
          'comparación con la cifra eco de 14 servicios es aproximada.'),
      notes_sha='5344b5d47a8d0797bfc8b3b2d22279286bf6538bc7dd3eed95e9c04e3edbac6f'),
 # ---- laundry_wash ----
 dict(id='wash_cold', group='laundry_wash', carrier='electricity', unit='use',
      kwh=0.350, en='Washing machine, cold (20 C)', ja='洗濯機（20°C）',
      es='Lavado en frío (20 °C)', conf='high', presets=ONE_LOAD,
      sources=[BOSCH_WM_20],
      notes=(
          'Bosch WNA14400GR Cottons 20 C at 9.0 kg, EN50229. Three temperatures '
          'from one machine, one standard and one document.'),
      notes_ja=(
          'Bosch WNA14400GRの綿コース20°C、9.0 kgでの'
          'EN50229の値です。3つの温度は、同じ1台の機種、同じ規格、同じ'
          '文書から取っています。'),
      notes_es=(
          'Bosch WNA14400GR, programa Algodón a 20 °C con 9,0 kg, EN50229. Las '
          'tres temperaturas salen de una misma máquina, una misma norma y un '
          'mismo documento.'),
      notes_sha='8ce8e04f1bf1269e2d5ff9dd0b54608ae36d4dd565fe332c3dd9f6cf70aaef23'),
 dict(id='wash_warm', group='laundry_wash', carrier='electricity', unit='use',
      kwh=1.300, en='Washing machine, warm (40 C)', ja='洗濯機（40°C）',
      es='Lavado templado (40 °C)', conf='high', presets=ONE_LOAD,
      sources=[BOSCH_WM_40],
      notes=(
          'Bosch WNA14400GR Cottons 40 C at 9.0 kg, EN50229.'),
      notes_ja=(
          'Bosch WNA14400GRの綿コース40°C、9.0 kgでの'
          'EN50229の値です。'),
      notes_es=(
          'Bosch WNA14400GR, programa Algodón a 40 °C con 9,0 kg, EN50229.'),
      notes_sha='6ac33dd7ba347fbdebb2f74751815cd59f0815fff9b1d9e375a821b406e53fb8'),
 dict(id='wash_hot', group='laundry_wash', carrier='electricity', unit='use',
      kwh=1.700, en='Washing machine, hot (60 C)', ja='洗濯機（60°C）',
      es='Lavado en caliente (60 °C)', conf='medium', presets=ONE_LOAD,
      sources=[BOSCH_WM_60],
      notes=(
          'Bosch WNA14400GR Cottons 60 C at 9.0 kg, from its EN50229 programme '
          'table. The same table lists the Eco 40-60 programme at 1.120 kWh for '
          '9.0 kg, so the programme a user picks also changes the energy. '
          'Confidence is medium, not high: the figure is exact for this machine, '
          "but other machines' 60 C programmes may differ."),
      notes_ja=(
          'Bosch WNA14400GRの綿コース60°C、9.0 kgの値'
          'で、EN50229のコース表によります。同じ表ではEco 40-60'
          'コースが9.0 kgで1.120 kWhなので、どのコースを選ぶかで'
          'もエネルギーは変わります。信頼度は「高」ではなく「中」です：この機種'
          'の値としては正確ですが、他の機種の60°Cコースは異なる場合がありま'
          'す。'),
      notes_es=(
          'Bosch WNA14400GR, programa Algodón a 60 °C con 9,0 kg, según su tabla '
          'de programas EN50229. La misma tabla da 1,120 kWh para el programa '
          'Eco 40-60 con 9,0 kg, así que el programa que elige el usuario '
          'también cambia la energía. La confianza es media, no alta: la cifra '
          'es exacta para esta máquina, pero los programas de 60 °C de otras '
          'máquinas pueden ser distintos.'),
      notes_sha='b237120092b2608fe17ad8d275301f79cd0fac9013dbcb2a7b1deed4a2f08bbe'),
 # ---- laundry_dry ----
 dict(id='dryer_vented', group='laundry_dry', carrier='electricity', unit='use',
      kwh=4.63, en='Tumble dryer (conventional)', ja='乾燥機（ヒーター式）',
      es='Secadora (por resistencia)', conf='medium', presets=ONE_LOAD,
      sources=[BOSCH_DRY_C],
      notes=(
          'The cited Bosch model is a condenser dryer (8 kg), not a vented one: '
          'no vented-dryer source is archived. The app ships the 4.63 kWh of '
          'its standard cotton programme at full load as the figure for a '
          'conventional dryer.'),
      notes_ja=(
          '引用しているBoschの機種は排気式ではなく、コンデンサー式の乾燥機'
          '（8 kg）です。排気式乾燥機の出典は保存されていません。アプリは、'
          'この機種の標準綿コースの満載時の値4.63 kWhを、ヒーター式乾燥機'
          'の値として採用しています。'),
      notes_es=(
          'El modelo de Bosch citado es una secadora de condensación (8 kg), no '
          'de evacuación: no hay ninguna fuente archivada de una secadora de '
          'evacuación. La app usa los 4,63 kWh de su programa estándar de '
          'algodón a plena carga como la cifra de una secadora por resistencia.'),
      notes_sha='9b3d447e2f0683cb47395b5c16a0a8fe94815e628f3a5847f0b6934a3cc072c6'),
 dict(id='dryer_heatpump', group='laundry_dry', carrier='electricity', unit='use',
      kwh=2.05, en='Tumble dryer (heat pump)', ja='乾燥機（ヒートポンプ式）',
      es='Secadora (bomba de calor)', conf='high', presets=ONE_LOAD,
      sources=[BOSCH_DRY_HP],
      notes=(
          'Ships the verified figure exactly. Dryer type is a picker choice, not '
          'a footnote: the two differ by 2.3x.'),
      notes_ja=(
          '確認済みの値をそのまま採用しています。乾燥機の方式は脚注ではなく、選'
          '択肢として選べるようにしています。2つの差は2.3倍あるからです。'),
      notes_es=(
          'Se usa exactamente la cifra verificada. El tipo de secadora es una '
          'opción del selector, no una nota al pie: una gasta 2,3 veces lo que '
          'la otra.'),
      notes_sha='bb3e350bcd655a911cc19da119ce7cfe366ff7c68babff9946c6985f059db025'),
 dict(id='line_dry', group='laundry_dry', carrier='none', unit='use',
      kwh=0, en='Line drying', ja='自然乾燥', es='Secado al aire',
      conf='high', presets=ONE_LOAD, sources=[],
      notes=(
          'Zero by definition, and the only entry with carrier "none". This '
          'covers drying outdoors or on a rack. Running a dehumidifier to dry '
          'clothes indoors uses electricity, which this entry does not count.'),
      notes_ja=(
          '定義上ゼロで、エネルギー源が「none」の唯一の項目です。屋外や物干'
          'しラックで干す場合を対象としています。室内で乾かすために除湿機を使う'
          'と電気を消費しますが、この項目には含みません。'),
      notes_es=(
          'Cero por definición, y la única entrada con vector energético «none». '
          'Cubre el secado al aire libre o en un tendedero. Usar un '
          'deshumidificador para secar la ropa dentro de casa consume '
          'electricidad, que esta entrada no cuenta.'),
      notes_sha='f18a4e693f24fb28a841d7c804388348a922cb8dd0faff07f5afe8f9e42092f0'),
 # ---- space_heat / space_cool ----
 dict(id='aircon_heating', group='space_heat', carrier='electricity', unit='hour',
      kwh=0.211124, en='Air conditioner, heating', ja='エアコン暖房',
      es='Aire acondicionado, calefacción', conf='high',
      presets=ONE_HOUR + EVENING_4H,
      sources=[METI_AC_HEAT, METI_BASIS, PANA_AC],
      notes=(
          'METI publishes 35.68 kWh/year saved by shortening heating by one hour '
          'a day on a 2.5 kW unit, modelled on a wooden south-facing house in '
          "Tokyo (JIS C9612:2013). METI's calculation basis sets the 暖房期間 "
          '(heating season) at 169 days, so that is 35.68 / 169 = 0.211124 '
          'kWh/h. An average hour of use, not the rating: the Panasonic CS-227VB '
          'JIS rating is 455 W, about 2.2x higher, because it is measured at the '
          'rated output under fixed test conditions, not averaged over real use. '
          'Do not "correct" this to the catalogue figure. The current METI page '
          'states no setpoint for this figure and no hours per day for its '
          'setpoint savings, so a per-hour setpoint step cannot be derived and '
          'no setpoint presets ship.'),
      notes_ja=(
          '資源エネルギー庁は、2.5kWのエアコンの暖房を1日1時間短縮すると'
          '年間35.68 kWhの省エネになると公表しています。東京をモデルと'
          'した木造南向き住宅を想定した値です（JIS C9612:2013）。'
          '資源エネルギー庁の算出根拠では暖房期間を169日としているので、35'
          '.68 / 169 = 0.211124 kWh/hになります。定格'
          '値ではなく、平均的な1時間の使用の値です：Panasonic CS-'
          '227VBのJIS定格は455 Wで約2.2倍高いですが、これは実際'
          'の使用の平均ではなく、決まった試験条件で定格能力を出したときの値だか'
          'らです。この値をカタログ値に「修正」しないでください。現在の資源エネ'
          'ルギー庁のページは、この値の設定温度も、設定温度による省エネの1日あ'
          'たりの使用時間も示していません。そのため1時間あたりの設定温度の差分'
          'は導けず、設定温度のプリセットは用意していません。'),
      notes_es=(
          'METI publica que acortar una hora al día la calefacción de un aparato '
          'de 2,5 kW ahorra 35,68 kWh/año, con un modelo de casa de madera '
          'orientada al sur en Tokio (JIS C9612:2013). La base de cálculo de '
          'METI fija el 暖房期間 (temporada de calefacción) en 169 días, así que son '
          '35,68 / 169 = 0,211124 kWh/h. Es una hora de uso media, no la '
          'potencia nominal: la potencia nominal JIS del Panasonic CS-227VB es '
          'de 455 W, unas 2,2 veces más, porque se mide a la potencia nominal en '
          'condiciones de ensayo fijas, no como media del uso real. No '
          '«corrijas» esta cifra con la del catálogo. La página actual de METI '
          'no indica la consigna de esta cifra ni las horas al día de su ahorro '
          'por grado, así que no se puede derivar el incremento por hora y no '
          'hay ajustes de temperatura.'),
      notes_sha='df71cc848442738d4d1ef9d1b7f0c1cead610de85e9771826af36fbdd9e64f0a'),
 dict(id='portable_electric_heater', group='space_heat',
      carrier='electricity', unit='hour',
      kwh=1.2, en='Portable electric heater', ja='電気ストーブ／セラミックファンヒーター',
      es='Calefactor eléctrico portátil', conf='medium', presets=EVENING_4H,
      sources=[OCWR],
      notes=(
          '1.2 kW is an app choice: a plug-in electric resistance heater on a '
          'high setting, inside the 400-1,500 W range that OCWR gives for '
          'average electric space heaters. It never means a gas-fed radiator. '
          'The app does not use "space heater" as a term, because in British '
          'English it reads as the whole category of space heating. The figure '
          'is the draw on high, so thermostatic cycling reduces the true average '
          'once the room is warm.'),
      notes_ja=(
          '1.2 kWはアプリが選んだ値で、コンセントにつなぐ電気抵抗式のヒー'
          'ターを「強」で使う場合です。OCWRが示す一般的な電気ヒーターの40'
          '0〜1,500 Wの範囲に入っています。ガスを使う暖房器具は含みませ'
          'ん。英語の「space heater」はイギリス英語では暖房全般を指'
          'すと読まれるため、アプリでは用語として使っていません。「強」での消費'
          '電力なので、部屋が暖まるとサーモスタットによる入り切りで実際の平均は'
          '下がります。'),
      notes_es=(
          '1,2 kW es una elección de la app: un calefactor eléctrico de '
          'resistencia que se enchufa, en un ajuste alto, dentro del rango de '
          '400-1.500 W que la OCWR da para los calefactores eléctricos medios. '
          'Nunca se refiere a un radiador de gas. La app no usa el término '
          'inglés «space heater», porque en inglés británico se entiende como '
          'toda la categoría de la calefacción de espacios. La cifra es el '
          'consumo en alto, así que los ciclos del termostato reducen la media '
          'real cuando la habitación ya está caliente.'),
      notes_sha='47456edc96c9eaf9d5de565a9a72b56a88346693964a82de9084fed1ed2154d2'),
 dict(id='kotatsu', group='space_heat', carrier='electricity', unit='hour',
      kwh=0.18, en='Kotatsu (heated table)', ja='こたつ',
      es='Kotatsu (mesa con calefactor)',
      conf='medium', presets=EVENING_4H, sources=[METRO, SUNDRUG_KOTATSU],
      notes=(
          'Makers publish a 標準（平均）消費電力量 in Wh: a per-hour average over a run of '
          '5 hours, as the cited Metro page states. It is already '
          'thermostat-averaged and entirely separate from the 消費電力 nameplate. '
          '0.18 is one model on its high setting: the Sundrug listing of the '
          'Metro MHU-601ET(DKB)L heater unit gives about 180 Wh per hour on 強 '
          '(high) and about 70 Wh on 弱 (low). A lower setting uses less. Never '
          'the 300-600 W nameplate (this unit is 600 W at most). Heated carpets '
          "(電気カーペット) are NOT this entry: the app's research put a carpet on 中 at "
          'about 0.33 kWh/h, nearly twice this figure, so logging one here would '
          'understate it by about 1.8x.'),
      notes_ja=(
          'メーカーはWh単位の標準（平均）消費電力量を公表しています。引用して'
          'いるメトロのページが示すとおり、5時間運転したときの1時間あたりの平'
          '均値です。これはサーモスタットによる入り切りをすでに平均した値で、銘'
          '板の消費電力とはまったく別物です。0.18は1つの機種の「強」の設定の'
          '値です：サンドラッグに掲載されたメトロのMHU-601ET(DKB)Lヒー'
          'ターユニットは、1時間あたり「強」で約180 Wh、「弱」で約70 Wh'
          'です。弱い設定ではこれより少なくなります。300〜600 Wの銘板値は決'
          'して使いません（このユニットは最大600 W）。電気カーペットはこの項'
          '目に含みません：アプリの調査では、カーペットは「中」で約0.33 kW'
          'h/hと、この値の2倍近くでした。ここに記録すると約1.8倍の過小評価'
          'になります。'),
      notes_es=(
          'Los fabricantes publican el 標準（平均）消費電力量 en Wh: una media por hora '
          'durante 5 horas de funcionamiento, como indica la página de Metro '
          'citada. Ya está promediada por el termostato y es totalmente distinta '
          'de la potencia nominal (消費電力). 0,18 es un solo modelo en su ajuste '
          '強 (alto): la ficha de Sundrug de la unidad calefactora Metro '
          'MHU-601ET(DKB)L da unos 180 Wh por hora en 強 (alto) y unos 70 Wh en '
          '弱 (bajo). Un ajuste más bajo consume menos. Nunca los 300-600 W '
          'nominales (esta unidad tiene 600 W como máximo). Las alfombras '
          'eléctricas (電気カーペット) NO son esta entrada: la investigación de la app '
          'situó una alfombra en 中 (medio) en unos 0,33 kWh/h, casi el doble de '
          'esta cifra, así que registrarla aquí la subestimaría unas 1,8 veces.'),
      notes_sha='fc0483eff47e768a8ac8904421919637297a1f1320272d31d748382cb85873eb'),
 dict(id='electric_blanket', group='space_heat', carrier='electricity', unit='hour',
      kwh=0.022, en='Electric blanket', ja='電気毛布', es='Manta eléctrica',
      conf='medium', presets=EVENING_4H, sources=[ENECHANGE],
      notes=(
          "Yamazen's per-setting figures for a single-size blanket (model "
          'YMS-F36P), as listed by enechange. Another cycling appliance whose '
          'nameplate is never the shipped value. Ships the 適温 setting at exactly '
          '22 Wh/h, not the 弱 13 Wh/h the quote also lists.'),
      notes_ja=(
          'enechangeが掲載している、山善（Yamazen）のシングルサ'
          'イズ電気毛布（YMS-F36P）の設定ごとの値です。これも入り切りす'
          'る機器で、銘板の値は採用しません。「適温」の22 Wh/hをそのまま'
          '採用しており、引用元が併記している「弱」の13 Wh/hではありませ'
          'ん。'),
      notes_es=(
          'Cifras por ajuste de una manta Yamazen de tamaño individual (modelo '
          'YMS-F36P), según enechange. Otro aparato que funciona por ciclos y '
          'cuya potencia nominal nunca es el valor que se usa. Se usa '
          'exactamente el ajuste 適温 (temperatura adecuada), 22 Wh/h, no el 弱 '
          '(bajo), 13 Wh/h, que la cita también recoge.'),
      notes_sha='3caeaaa734ca1294461b5688f5157c0e1a039d06162b239dc5c33ffdcc242b4f'),
 dict(id='aircon_cooling', group='space_cool', carrier='electricity', unit='hour',
      kwh=0.226607, en='Air conditioner, cooling', ja='エアコン冷房',
      es='Aire acondicionado, refrigeración', conf='high',
      presets=ONE_HOUR + EVENING_4H,
      sources=[METI_AC_COOL, METI_BASIS, PANA_AC],
      notes=(
          'METI publishes 25.38 kWh/year saved by shortening cooling by one hour '
          'a day on a 2.5 kW unit, modelled on a wooden south-facing house in '
          "Tokyo (JIS C9612:2013). METI's calculation basis sets the 冷房期間 "
          '(cooling season) at 112 days, so that is 25.38 / 112 = 0.226607 '
          'kWh/h. An average hour of use, not the rating: the Panasonic CS-227VB '
          'JIS rating is 435 W, about 1.9x higher. The current METI page states '
          'no setpoint for this figure and no hours per day for its setpoint '
          'savings, so a per-hour setpoint step cannot be derived and no '
          'setpoint presets ship.'),
      notes_ja=(
          '資源エネルギー庁は、2.5kWのエアコンの冷房を1日1時間短縮すると'
          '年間25.38 kWhの省エネになると公表しています。東京をモデルと'
          'した木造南向き住宅を想定した値です（JIS C9612:2013）。'
          '資源エネルギー庁の算出根拠では冷房期間を112日としているので、25'
          '.38 / 112 = 0.226607 kWh/hになります。定格'
          '値ではなく、平均的な1時間の使用の値です：Panasonic CS-'
          '227VBのJIS定格は435 Wで、約1.9倍高くなっています。現'
          '在の資源エネルギー庁のページは、この値の設定温度も、設定温度による省'
          'エネの1日あたりの使用時間も示していません。そのため1時間あたりの設'
          '定温度の差分は導けず、設定温度のプリセットは用意していません。'),
      notes_es=(
          'METI publica que acortar una hora al día el aire acondicionado de un '
          'aparato de 2,5 kW ahorra 25,38 kWh/año, con un modelo de casa de '
          'madera orientada al sur en Tokio (JIS C9612:2013). La base de cálculo '
          'de METI fija el 冷房期間 (temporada de refrigeración) en 112 días, así '
          'que son 25,38 / 112 = 0,226607 kWh/h. Es una hora de uso media, no la '
          'potencia nominal: la potencia nominal JIS del Panasonic CS-227VB es '
          'de 435 W, unas 1,9 veces más. La página actual de METI no indica la '
          'consigna de esta cifra ni las horas al día de su ahorro por grado, '
          'así que no se puede derivar el incremento por hora y no hay ajustes '
          'de temperatura.'),
      notes_sha='6a81e6e430fea5e19d1bd913e780d751d6a1e6d7778766fc31f4d7121dcd1b44'),
 dict(id='fan', group='space_cool', carrier='electricity', unit='hour',
      kwh=0.022, en='Electric fan', ja='扇風機',
      es='Ventilador', conf='medium',
      presets=[P('one_hour', '1 hour', '1時間', '1 hora', 1.0),
               P('evening_4h', 'An evening (4 h)', '夜に4時間',
                 'Una tarde (4 h)', 4.0)],
      sources=[PANA_FAN],
      notes=(
          'Panasonic F-CV339 DC living fan at notch 8 (強), the top of its 8 '
          'speed settings: 22 W. That is the same basis as the '
          'use_fan_instead_of_ac action, so the calculator and the action '
          'library cannot disagree. A fan at a fixed notch draws constant power, '
          'so the nameplate-vs-cycling rule does not bind. The top notch is the '
          'conservative direction for the fan-vs-aircon lesson.'),
      notes_ja=(
          'Panasonic F-CV339（DCリビング扇）のノッチ8（強）'
          'の値で、8段階の風量の最大です：22 W。use_fan_inste'
          'ad_of_acアクションと同じ基準にしているため、計算機とアクショ'
          'ンライブラリの値が食い違うことはありません。扇風機は風量を固定すれば'
          '消費電力が一定なので、「銘板値か入り切りか」のルールは当てはまりませ'
          'ん。最大の風量は、扇風機とエアコンを比べる学びにとって控えめな方向の'
          '値です。'),
      notes_es=(
          'Ventilador de salón DC Panasonic F-CV339 en la velocidad 8 (強), la '
          'más alta de sus 8 velocidades: 22 W. Es la misma base que la acción '
          'use_fan_instead_of_ac, para que la calculadora y la biblioteca de '
          'acciones no puedan contradecirse. Un ventilador a velocidad fija '
          'consume una potencia constante, así que la regla de potencia nominal '
          'frente a ciclos no se aplica. La velocidad más alta es la elección '
          'prudente al comparar ventilador y aire acondicionado, porque no '
          'exagera la ventaja del ventilador.'),
      notes_sha='f006f120d756109a78d381ba253ee5e26c6d932054880335bb3922f6f3f8e01e'),
 # ---- boil ----
 dict(id='kettle', group='boil', carrier='electricity', unit='use',
      kwh=0.116278, en='Electric kettle, 1 L', ja='電気ケトル（1L）',
      es='Hervidor eléctrico, 1 L', conf='medium_high', presets=BOIL_PRESETS,
      sources=[KETTLE],
      notes=(
          'Physics floor for boiling 1 L from 15 C is 0.09883611 kWh (1 kg x '
          '4.186 kJ/kg-K x 85 K); divided by a kettle efficiency of 0.85. '
          'Metered cross-check in the same paper: 1.50 L from 18 C consumed 0.17 '
          'kWh = 0.113 kWh/L.'),
      notes_ja=(
          '15°Cの水1 Lを沸かすのに物理的に最低限必要なエネルギーは0.0'
          '9883611 kWhです（1 kg × 4.186 kJ/kg-K'
          ' × 85 K）。これを電気ケトルの効率0.85で割っています。同じ'
          '論文の実測による照合では、18°Cの水1.50 Lで0.17 kWh'
          'を消費し、0.113 kWh/Lでした。'),
      notes_es=(
          'El mínimo físico para hervir 1 L desde 15 °C es 0,09883611 kWh (1 kg '
          '× 4,186 kJ/kg-K × 85 K), dividido entre una eficiencia del hervidor '
          'de 0,85. Comprobación con medidor en el mismo artículo: 1,50 L desde '
          '18 °C consumieron 0,17 kWh = 0,113 kWh/L.'),
      notes_sha='cee5d7b5f524f3417a197f3748fd321864db64f10c529024e2c1501ef631c1c4'),
 dict(id='ih_hob', group='boil', carrier='electricity', unit='use',
      kwh=0.116598, en='Induction hob, boil 1 L', ja='IHクッキングヒーター（1L沸かす）',
      es='Placa de inducción, hervir 1 L', conf='medium_high', presets=BOIL_PRESETS,
      sources=[FRONTIER_IH],
      notes=(
          'The same 0.09883611 kWh floor divided by 0.847667, the mean of three '
          'induction cooktops measured to ASTM F1521. Within 0.3% of the kettle, '
          'which is the point: this is a tie, and the app says so.'),
      notes_ja=(
          '同じ0.09883611 kWhの下限を0.847667で割った値で'
          'す。これは、ASTM F1521に基づいて測定したIHクッキングヒー'
          'ター3台の平均です。電気ケトルとの差は0.3%以内で、そこが要点です'
          '：これは引き分けであり、アプリもそう表示します。'),
      notes_es=(
          'El mismo mínimo de 0,09883611 kWh dividido entre 0,847667, la media '
          'de tres placas de inducción medidas según ASTM F1521. Queda a menos '
          'del 0,3% del hervidor, y esa es la clave: es un empate, y la app lo '
          'dice.'),
      notes_sha='45cfab90b82ac81e7698421b955db6e51b56a81c5cd35eac9704732da634ab65'),
 dict(id='gas_hob', group='boil', carrier='gas', unit='use',
      kwh=0.282389, en='Gas hob, boil 1 L', ja='ガスコンロ（1L沸かす）',
      es='Placa de gas, hervir 1 L', conf='medium', presets=BOIL_PRESETS,
      sources=[FRONTIER_GAS],
      notes=(
          'The same 0.09883611 kWh floor divided by 0.35. That efficiency is a '
          'physical spread, not measurement noise: 31.9% for an oversized US '
          'burner in an ASTM lab test, 38-42% for right-sized home measurements '
          'with a lid. 0.35 is the chosen midpoint.'),
      notes_ja=(
          '同じ0.09883611 kWhの下限を0.35で割った値です。この'
          '効率の幅は測定誤差ではなく、物理的なばらつきです：ASTMの実験室試'
          '験で大きすぎる米国のバーナーを使うと31.9%、家庭で鍋に合った火口'
          'とふたを使った測定では38〜42%です。0.35はその中間として選ん'
          'だ値です。'),
      notes_es=(
          'El mismo mínimo de 0,09883611 kWh dividido entre 0,35. Esa eficiencia '
          'es una dispersión física, no ruido de medición: 31,9% con un quemador '
          'estadounidense sobredimensionado en una prueba de laboratorio ASTM, '
          '38-42% en mediciones domésticas con un quemador del tamaño adecuado y '
          'tapa. 0,35 es el punto medio elegido.'),
      notes_sha='849ab501d4d9eb95b88b17027f7bb62cde64fdce641073b05637a92e79b0cffe'),
 # ---- cook ----
 dict(id='oven', group='cook', carrier='electricity', unit='use',
      kwh=0.823, en='Electric oven, 1 bake', ja='電気オーブン（1回）',
      es='Horno eléctrico, 1 horneado', conf='medium',
      presets=[P('one_bake', '1 bake', '1回焼く', '1 horneado', 1),
               P('two_bakes', '2 bakes', '2回焼く', '2 horneados', 2)],
      sources=[EU_OVEN],
      notes=(
          'PER BAKE CYCLE, not per hour, and that is structural rather than a '
          'gap: DOE never adopted an active-mode oven standard and ENERGY STAR '
          'does not certify ovens, both citing use-pattern variability, so no '
          'per-hour figure exists anywhere. Do not "fix" it to an hourly unit. '
          'From the EU formula at 60-70 L cavities (0.802-0.844), shipping the '
          '0.823 midpoint. Lowest confidence of the cooking entries: it is an '
          'EU-to-US proxy.'),
      notes_ja=(
          '1時間あたりではなく「焼き1回あたり」の値で、これはデータの欠落では'
          'なく構造上の理由によるものです。米国エネルギー省（DOE）はオーブン'
          'の稼働時の基準を採用したことがなく、ENERGY STARもオーブン'
          'を認証していません。どちらも使い方のばらつきを理由に挙げており、1時'
          '間あたりの値はどこにも存在しません。時間単位の値に「修正」しないでく'
          'ださい。EUの算定式で庫内容量60〜70 Lとすると0.802〜0.'
          '844となり、その中間の0.823を採用しています。調理の項目の中では'
          '最も信頼度が低い値です：EUの値を米国の代わりに使っています。'),
      notes_es=(
          'POR CICLO DE HORNEADO, no por hora, y eso es estructural, no una '
          'laguna: el DOE nunca adoptó una norma para hornos en modo activo y '
          'ENERGY STAR no certifica hornos, ambos por la variabilidad de los '
          'patrones de uso, así que no existe una cifra por hora en ninguna '
          'parte. No lo «arregles» pasándolo a una unidad por hora. Con la '
          'fórmula de la UE para cavidades de 60-70 L (0,802-0,844), se usa el '
          'punto medio, 0,823. Es la entrada de cocina con menor confianza: es '
          'una aproximación de la UE aplicada a EE. UU.'),
      notes_sha='9bf4876ff113e4624f6a2f50a0bc4eec964e2387425a520481f6624a15226062'),
 dict(id='microwave', group='cook', carrier='electricity', unit='minute',
      kwh=0.019444, en='Microwave', ja='電子レンジ', es='Microondas', conf='medium',
      presets=[P('two_min', '2 minutes', '2分', '2 minutos', 2),
               P('ten_min', '10 minutes', '10分', '10 minutos', 10)],
      sources=[],
      notes=(
          'The advertised wattage of a microwave is its OUTPUT, not its draw. '
          'The app assumes a 700 W-output unit at 60% conversion efficiency, '
          'which draws 1167 W: 10 minutes is 0.194444 kWh and one minute is '
          '0.019444. '
          'The 700 W and the 60% are both app assumptions with no archived '
          'source, so this entry carries no citation. It is the weakest term in '
          'any oven-vs-microwave comparison.'),
      notes_ja=(
          '電子レンジの表示ワット数は消費電力ではなく出力です。アプリは出力70'
          '0 Wの機種が変換効率60%で動くと仮定しており、その消費電力は11'
          '67 Wです：10分で0.194444 kWh、1分あたり0.019444にな'
          'ります。700 Wと60%はどちらもアプリの仮定で、保存された出典が'
          'ないため、この項目には出典を付けていません。オーブンと電子レンジの比'
          '較では最も弱い項です。'),
      notes_es=(
          'La potencia anunciada de un microondas es la de SALIDA, no la que '
          'consume. La app supone un aparato de 700 W de salida con un 60% de '
          'eficiencia de conversión, que consume 1.167 W: 10 minutos son 0,194444 '
          'kWh y un minuto, 0,019444. Los 700 W y el 60% son suposiciones de la app '
          'sin ninguna fuente archivada, así que esta entrada no lleva cita. Es '
          'el término más débil de cualquier comparación entre horno y '
          'microondas.'),
      notes_sha='d355dcedca3a78f038bc234af16d3396bc31c61d2a33e9a822a345de6b946a82'),
 dict(id='rice_cooker', group='cook', carrier='electricity', unit='use',
      kwh=0.158, en='Rice cooker, one cycle', ja='炊飯器（1回炊飯）',
      es='Arrocera, un ciclo', conf='high',
      presets=[P('one_cycle', '1 cycle (5.5 go)', '1回（5.5合）', '1 ciclo (5,5 go)', 1)],
      sources=[RICE],
      notes=(
          '158 Wh per cook cycle for an IH 5.5-8合 machine, sourced to '
          '省エネルギーセンター実測値 and shipped exactly.'),
      notes_ja=(
          'IH式5.5〜8合炊きの炊飯器で、1回の炊飯あたり158 Whです。'
          '出典は省エネルギーセンター実測値で、値をそのまま採用しています。'),
      notes_es=(
          '158 Wh por ciclo de cocción en una arrocera IH de 5,5-8 go (合), según '
          '省エネルギーセンター実測値, sin redondear.'),
      notes_sha='286eb4eda88f768bf64d5420e4168817d5611a73dddff1f3816ed1a7d7e54e5e'),
 dict(id='rice_cook_keepwarm', group='cook', carrier='electricity', unit='use',
      kwh=0.224, en='Rice cooker, cycle + 4 h keeping warm',
      ja='炊飯器（1回炊飯＋4時間保温）',
      es='Arrocera, ciclo + 4 h manteniendo caliente', conf='high',
      presets=[P('cycle_plus_four', '1 cycle + 4 h keeping warm',
                 '1回炊飯＋4時間保温', '1 ciclo + 4 h manteniendo caliente', 1)],
      sources=[RICE],
      notes=(
          '0.158 kWh for the cycle (the rice_cooker entry) plus 4 x 16.5 Wh/h '
          'keeping warm = 0.224 kWh, all on the same measured basis. Ships as '
          'one figure because keeping warm never happens without a cycle first: '
          'held alone it ranked below the cycle and read as though holding rice '
          'were the cheaper option, which is not a choice anyone has. The 4 '
          'hours is the guideline the source states: past about 4 hours, '
          'reheating in a microwave uses less than holding, and past 7-8 hours, '
          'cooking twice does.'),
      notes_ja=(
          '炊飯1回分の0.158 kWh（「炊飯器（1回炊飯）」の値）に保温4'
          ' × 16.5 Wh/hを加えて0.224 kWhで、すべて同じ実測'
          '基準です。保温は必ず炊飯のあとに行うものなので、1つの値にまとめてい'
          'ます。保温だけを単独で載せると炊飯より下位に並び、ご飯を保温する方が'
          '安い選択肢であるかのように読めてしまいますが、そのような選択肢は誰に'
          'もありません。4時間は出典が示す目安です。約4時間を超えると電子レン'
          'ジで温め直す方が保温より少なく、7〜8時間を超えると炊き直す方が少な'
          'くなります。'),
      notes_es=(
          '0,158 kWh del ciclo (la entrada «Arrocera, un ciclo») más 4 × 16,5 '
          'Wh/h manteniendo caliente = 0,224 kWh, todo sobre la misma base '
          'medida. Va como una sola cifra porque mantener caliente nunca ocurre '
          'sin un ciclo previo: por separado quedaba por debajo del ciclo y '
          'parecía que mantener el arroz caliente fuera la opción más barata, '
          'una elección que nadie tiene. Las 4 horas son la pauta que da la '
          'fuente: pasadas unas 4 horas, recalentar en el microondas gasta menos '
          'que mantenerlo caliente, y pasadas 7-8 horas, también gasta menos '
          'cocinar dos veces.'),
      notes_sha='caf4b9589ec10930d1c38a3f64085924fd2d884285b9369002bf9440a05254e1'),
 # ---- lighting ----
 dict(id='led_bulb', group='lighting', carrier='electricity', unit='hour',
      kwh=0.0085, en='LED bulb (800 lm)', ja='LED電球（800lm）',
      es='Bombilla LED (800 lm)', conf='high',
      presets=ONE_HOUR + [EVENING_5H],
      sources=[BULBS],
      notes=(
          'A Philips 8.5 W A19 LED at 800 lumens, listed as equal to a 60 W '
          'bulb. 8.5 W for one hour is 0.0085 kWh. It is the smallest per-hour '
          'entry and the scale anchor the heat entries are read against.'),
      notes_ja=(
          '800ルーメンのPhilips 8.5 W A19 LED電球で、6'
          '0 W電球相当として販売されています。8.5 Wで1時間なら0.00'
          '85 kWhです。1時間あたりで最も小さい項目で、熱を使う項目を読む'
          'ときの目盛りの基準になります。'),
      notes_es=(
          'Una bombilla LED Philips A19 de 8,5 W y 800 lúmenes, que se vende '
          'como equivalente a una de 60 W. 8,5 W durante una hora son 0,0085 '
          'kWh. Es la entrada más pequeña por hora y la referencia de escala con '
          'la que se leen las entradas de calor.'),
      notes_sha='8bedd61b45cfb1331c7fcf6fe68cfa576cf255e81a95018836f773400dd99dc9'),
 dict(id='incandescent_bulb', group='lighting', carrier='electricity', unit='hour',
      kwh=0.06, en='Incandescent bulb (60 W)', ja='白熱電球（60W）',
      es='Bombilla incandescente (60 W)', conf='high',
      presets=ONE_HOUR + [EVENING_5H],
      sources=[BULBS],
      notes=(
          'A 60 W incandescent bulb: the bulb that an 800-lumen LED is listed as '
          'equal to and designed to replace. 60 W for one hour is 0.06 kWh, '
          '7.06x the LED.'),
      notes_ja=(
          '60 Wの白熱電球です：800ルーメンのLED電球が「相当」とされ、'
          '置き換えるために作られている電球です。60 Wで1時間なら0.06 '
          'kWhで、LEDの7.06倍です。'),
      notes_es=(
          'Una bombilla incandescente de 60 W: la bombilla a la que equivale, '
          'según su ficha, una LED de 800 lúmenes, diseñada para sustituirla. 60 '
          'W durante una hora son 0,06 kWh, 7,06 veces la LED.'),
      notes_sha='538490599623549de807706702a51ffb8695de7560b57e04feaecac2ff4b617b'),
 # ---- device ----
 dict(id='tv', group='device', carrier='electricity', unit='hour',
      kwh=0.079096, en='Television (50 inch)', ja='テレビ（50V型）',
      es='Televisor (50 pulgadas)', conf='high',
      presets=ONE_HOUR + [EVENING_3H],
      sources=[METI_TV],
      notes=(
          '28.87 kWh/year for one hour a day, sourced to 省エネルギーセンター実測値; TVs run '
          'year-round so that is 0.079096 kWh/h, about 79 W for a 50V型 set.'),
      notes_ja=(
          '1日1時間で年間28.87 kWhで、出典は省エネルギーセンター実測'
          '値です。テレビは1年中使うので0.079096 kWh/h、50V型'
          'で約79 Wになります。'),
      notes_es=(
          '28,87 kWh/año por una hora al día, según 省エネルギーセンター実測値; los '
          'televisores se usan todo el año, así que son 0,079096 kWh/h, unos 79 '
          'W para un aparato de 50V型 (50 pulgadas).'),
      notes_sha='c863ea4fbad3256de491c58a521a0ec973219717ddd45659996dab339752c92f'),
 dict(id='phone_charge', group='device', carrier='electricity', unit='use',
      kwh=0.015271, en='Phone charge', ja='スマートフォンの充電',
      es='Carga del móvil', conf='medium',
      presets=[P('one_charge', '1 full charge', '1回フル充電', '1 carga completa', 1)],
      sources=[IFIXIT],
      notes=(
          '12.98 Wh is the capacity iFixit lists for its aftermarket iPhone 15 '
          'replacement battery, not an Apple figure. It is divided by an assumed '
          '85% charging efficiency: 12.98 / 0.85 = 15.271 Wh. The 85% is an app '
          'assumption with no archived source. About 7 g CO2e per charge: small '
          'loads are never rounded up, because their honest smallness is why '
          'this entry ships.'),
      notes_ja=(
          '12.98 Whは、iFixitが販売するiPhone 15用の互換'
          '交換バッテリー（純正品ではない）について掲載している容量で、Appl'
          'eの値ではありません。これを充電効率85%と仮定して割っています：1'
          '2.98 / 0.85 = 15.271 Wh。85%はアプリの仮定'
          'で、保存された出典はありません。1回の充電あたり約7 g CO2eで'
          'す。小さな負荷を切り上げることはしません。小さいことを正直に示すこと'
          'こそ、この項目を載せている理由だからです。'),
      notes_es=(
          '12,98 Wh es la capacidad que iFixit indica para su batería de '
          'repuesto no original del iPhone 15, no una cifra de Apple. Se divide '
          'entre una eficiencia de carga supuesta del 85%: 12,98 / 0,85 = 15,271 '
          'Wh. El 85% es una suposición de la app sin ninguna fuente archivada. '
          'Unos 7 g CO2e por carga: las cargas pequeñas nunca se redondean al '
          'alza, porque su pequeñez, contada con honestidad, es la razón de que '
          'esta entrada exista.'),
      notes_sha='5cffe7bd8a1beef204665364a90e1ffea72c10f16323ac6810b31fd7cd978c5a'),
 dict(id='laptop_charge', group='device', carrier='electricity', unit='use',
      kwh=0.063294, en='Laptop charge', ja='ノートパソコンの充電',
      es='Carga del portátil', conf='medium',
      presets=[P('one_charge', '1 full charge', '1回フル充電', '1 carga completa', 1)],
      sources=[APPLE_MBA, METI_LAPTOP],
      notes=(
          'A 53.8 Wh battery (13-inch MacBook Air) divided by an assumed 85% '
          'charging efficiency: 53.8 / 0.85 = 63.294 Wh. The 85% is an app '
          'assumption with no archived source. This is the energy to charge the '
          "battery once. It is distinct from a laptop RUNNING: METI's figure of "
          '5.48 kWh a year for one hour a day works out at about 15 W.'),
      notes_ja=(
          '53.8 Whのバッテリー（13インチMacBook Air）を、充'
          '電効率85%と仮定して割った値です：53.8 / 0.85 = 63'
          '.294 Wh。85%はアプリの仮定で、保存された出典はありません。'
          'これはバッテリーを1回充電するエネルギーです。ノートパソコンを使って'
          'いる間の消費とは別物で、資源エネルギー庁の値（1日1時間で年間5.4'
          '8 kWh）からは約15 Wになります。'),
      notes_es=(
          'Una batería de 53,8 Wh (MacBook Air de 13 pulgadas) dividida entre '
          'una eficiencia de carga supuesta del 85%: 53,8 / 0,85 = 63,294 Wh. El '
          '85% es una suposición de la app sin ninguna fuente archivada. Es la '
          'energía para cargar la batería una vez. Es distinta de un portátil EN '
          'USO: la cifra de METI de 5,48 kWh al año por una hora al día equivale '
          'a unos 15 W.'),
      notes_sha='9821d8cae13d2c9fc2d7499c3164196d56cc88111309fda9b2d6b9eb31f8eaa5'),
 dict(id='standby', group='device', carrier='electricity', unit='day',
      kwh=0.8, en='Household standby', ja='待機電力（家全体）',
      es='Consumo en espera del hogar', conf='low',
      presets=[P('one_day', '1 day', '1日', '1 día', 1)],
      sources=[LBNL],
      notes=(
          '0.8 kWh/day, about 33 W over 24 hours, is an app estimate, not a '
          'measured figure. It was set as 25-40 always-on devices at about 1 W '
          'each. LBNL states that most products draw less than 0.5 W in standby, '
          'so 1 W per device is high: at 0.5 W each, 0.8 kWh/day would need '
          'about 67 devices. Against an assumed US home use of about 29 kWh/day, '
          '0.8 is about 2.8%, below the 5-10% of residential electricity use '
          'that LBNL gives for standby. The honest framing, which the copy must '
          'keep: per-device standby fell from 1-3 W to about 0.5 W while device '
          'counts rose faster, leaving roughly the same household total spread '
          'over many more products. Not "standby is trivial" and not "standby is '
          '10% of your bill". The estimate does not include always-on load '
          'installed by the builder (smoke alarms, thermostats, security), which '
          'a user cannot unplug.'),
      notes_ja=(
          '0.8 kWh/日（24時間で約33 W）はアプリの推定値で、測定値'
          'ではありません。常時通電の機器25〜40台、各約1 Wとして設定しま'
          'した。LBNLは、ほとんどの製品の待機電力は0.5 W未満だとしてい'
          'るため、1台あたり1 Wは高めです：各0.5 Wなら、0.8 kWh'
          '/日には約67台が必要です。1日約29 kWhを使うと仮定した米国の'
          '家庭に対しては、0.8は約2.8%で、LBNLが示す待機電力の割合（'
          '家庭の電力使用の5〜10%）を下回ります。表示する文言で守るべき正直'
          'な伝え方：機器1台あたりの待機電力は1〜3 Wから約0.5 Wまで下'
          'がりましたが、機器の数がそれ以上の速さで増えたため、家庭全体ではほぼ'
          '同じ量が、はるかに多くの製品に分散しています。「待機電力は取るに足ら'
          'ない」でも「待機電力は電気代の10%」でもありません。利用者がプラグ'
          'を抜けない、建築時に設置された常時通電の負荷（火災報知器、サーモスタ'
          'ット、防犯設備）は、この推定に含みません。'),
      notes_es=(
          '0,8 kWh/día, unos 33 W durante las 24 horas, es una estimación de la '
          'app, no una cifra medida. Se fijó como entre 25 y 40 aparatos siempre '
          'encendidos a aproximadamente 1 W cada uno. LBNL indica que la mayoría '
          'de los productos consumen menos de 0,5 W en espera, así que 1 W por '
          'aparato es alto: a 0,5 W cada uno, 0,8 kWh/día necesitarían unos 67 '
          'aparatos. Frente a un consumo supuesto de un hogar de EE. UU. de ~29 '
          'kWh/día, 0,8 es ~2,8%, por debajo del 5-10% del consumo eléctrico '
          'residencial que LBNL atribuye al consumo en espera. El enfoque '
          'honesto, que los textos deben mantener: el consumo en espera por '
          'aparato bajó de 1-3 W a unos 0,5 W mientras el número de aparatos '
          'crecía más deprisa, de modo que el total del hogar es más o menos el '
          'mismo, repartido entre muchos más productos. Ni «el consumo en espera '
          'es insignificante» ni «el consumo en espera es el 10% de tu factura». '
          'La estimación no incluye la carga permanente instalada por el '
          'constructor (detectores de humo, termostatos, seguridad), que el '
          'usuario no puede desenchufar.'),
      notes_sha='930d822016b5570da93992bf456856d9d28399e938e140201e9052055b71289f'),
]


def build():
    return {
        'metadata': {
            'version': 1,
            'scope': (
                'Lifecycle carrier factors: the kWh a behaviour consumes at the point '
                'of use, multiplied by a carrier factor. Electricity uses Ember\'s '
                'lifecycle CO2e grid factor and gas adds the well-to-tank term '
                '(extracting, processing and transporting the gas) to combustion, '
                'matching the transport dataset scope. Excludes appliance '
                'manufacturing, transmission and distribution losses, and water '
                'supply and treatment energy. One global grid factor for every user; '
                'per-country factors were considered and not shipped (decision E1). '
                'Whether a T&D correction is warranted is an open question rather '
                'than a settled exclusion (Plan/PDR_GRID_REGIONALISATION.md section '
                '4.6). Nearly every comparison here is within one carrier, where the '
                'grid factor cancels out entirely. NEVER sum a figure from this '
                'calculator with one from the food or transport calculators: food '
                'counts a cradle-to-retail lifecycle, transport counts fuel and '
                'energy per trip, and this counts the electricity or gas to run a '
                'home.'
            ),
            'grid_factor_g_per_kwh': 458,
            'grid_factor_source': (
                'Ember, Global Electricity Review 2026 (2025 world average, CO2e). '
                'Shared with data/app/transport_modes.json and pinned by a '
                'cross-dataset test. Decision E1, 2026-08-02.'
            ),
            'gas_factor_g_per_kwh': 212,
            'gas_factor_source': (
                'DEFRA/DESNZ 2026 natural gas, Gross CV: Scope 1 combustion 0.18231 '
                'plus Scope 3 well-to-tank 0.03021 = 0.21252 kg CO2e/kWh, rounded '
                'down. The combustion part is cross-checked against 資源エネルギー庁 '
                '(2.05 kg CO2/m3 over 45 MJ/m3 = 164.0 g CO2/kWh, 令和7年提出用代替値). '
                'Decision E2.'
            ),
            'verdict_min_percent': 20,
            'unit_note': (
                'kwh_per_unit is per stated unit: minute, hour, use or day. Values are '
                'stored unrounded and rounded only for display.'
            ),
            'awards_note': (
                'This calculator awards no points and logs no CO2 savings. Energy is a '
                'teaching tool, not a decision tool that generates actions: a shorter '
                'shower has no verifiable counterfactual, and the action library '
                'already covers the same behaviours. Decision 8.18, permanent, not '
                'deferred.'
            ),
            'research_doc': 'Plan/RESEARCH_ENERGY.md',
            'decisions_doc': 'Plan/PDR_ENERGY_CALCULATOR.md',
        },
        'behaviors': [
            {
                'id': b['id'],
                'comparable_group': b['group'],
                'carrier': b['carrier'],
                'unit': b['unit'],
                'kwh_per_unit': b['kwh'],
                'name_en': b['en'],
                'name_ja': b['ja'],
                'name_es': b['es'],
                'confidence': b['conf'],
                'presets': b['presets'],
                'default_preset_id': b['presets'][0]['id'],
                'calculation_notes': b['notes'],
                'calculation_notes_ja': b.get('notes_ja', ''),
                'calculation_notes_es': b.get('notes_es', ''),
                'calculation_notes_src_sha': b.get('notes_sha', ''),
                'sources': b['sources'],
            }
            for b in BEHAVIORS
        ],
    }


def validate(out):
    """Guard the shipped asset. Never assert: -O would strip it."""
    behaviors = out['behaviors']
    if len(behaviors) != EXPECTED_BEHAVIORS:
        sys.exit(f'{len(behaviors)} behaviors, expected '
                 f'{EXPECTED_BEHAVIORS}: move EXPECTED_BEHAVIORS and '
                 f'ENERGY_BEHAVIOR_COUNT in energy_behaviors_data.dart '
                 f'together, or the asset and the app disagree')
    counts = collections.Counter(b['id'] for b in behaviors)
    duplicates = sorted(i for i, n in counts.items() if n > 1)
    if duplicates:
        sys.exit('duplicate behavior id: ' + ', '.join(duplicates))
    untranslated = sorted(
        b['id'] for b in behaviors
        if not (b['calculation_notes_ja'] and b['calculation_notes_es']
                and b['calculation_notes_src_sha'])
    )
    if untranslated:
        sys.exit('calculation notes need notes_ja, notes_es and notes_sha: '
                 + ', '.join(untranslated))
    stale = sorted(
        b['id'] for b in behaviors
        if b['calculation_notes_src_sha'] != hashlib.sha256(
            b['calculation_notes'].encode('utf-8')).hexdigest()
    )
    if stale:
        sys.exit('notes changed since translation, re-translate and update '
                 'notes_sha: ' + ', '.join(stale))


def main():
    if len(sys.argv) > 1:
        sys.exit(__doc__)
    out = build()
    # Validate before writing: a half-right asset on disk plus a
    # non-zero exit is worse than no write at all.
    validate(out)
    with open(PATH, 'w', encoding='utf-8') as f:
        f.write(json.dumps(out, indent=2, ensure_ascii=False) + '\n')
    groups = collections.Counter(
        b['comparable_group'] for b in out['behaviors']
    )
    print(f'wrote {PATH}: {len(out["behaviors"])} behaviors')
    print('groups:', dict(groups))


if __name__ == '__main__':
    main()
