"""Write every Gemini prompt still to be generated: one .txt each, plus prompts.json for the copy page.

usage: python3 -I tools/make_prompts.py <outdir>
"""
import json
import os
import sys

STYLE = ("detailed hand-painted pixel-art style as the attached picture, same very wide panoramic framing (about 3:1), "
         "same camera (perfectly side-on, no tilt)")
END = ("The left and right edges must be plain and quiet so the picture can be mirrored and joined to itself.\n\n"
       "No main characters, no people on the floor, no text, no letters, no numbers, no logos, no club badges, "
       "no religious symbols, no blood, no watermark, no frame.")


def repaint(theme, scene, light, shirts):
    return (f"Repaint the attached picture as a themed fantasy version of the same place, for the background of a 2D side-scrolling "
            f"beat 'em up game. Same {STYLE}.\n\n"
            "MOST IMPORTANT: keep the layout exactly as in the attached picture. The floor must start at the same height, stay the same "
            "size, flat and empty, because characters walk on it. Keep the big shapes in the same places. Only change what things are "
            f"made of, the light and the mood.\n\nTheme: {theme}\n\nScene: {scene}\n\nLight: {light} Keep the floor calmer, plainer and "
            f"less saturated than the background, so that characters in {shirts} stand out clearly against it.\n\n{END}")


def fresh(theme, scene, light, shirts):
    return (f"Paint a new background for a 2D side-scrolling beat 'em up game. Same {STYLE}.\n\n"
            "MOST IMPORTANT: use the attached picture ONLY for its art style, camera and layout. The floor must start at exactly the same "
            "height as in the attached picture, fill the same lower part of the picture, and stay flat, empty and level from edge to edge, "
            "because characters walk on it. Do NOT copy its buildings, objects or colours: everything standing behind the floor is new."
            f"\n\nTheme: {theme}\n\nScene: {scene}\n\nLight: {light} Keep the floor calmer, plainer and less saturated than the "
            f"background, so that characters in {shirts} stand out clearly against it.\n\n{END}")


SHEET = ("Pixel-art sprite sheet for a 2D side-scrolling beat 'em up (16-bit arcade style, same style as the attached reference sheet; use "
         "the reference ONLY for art style, proportions and pose layout, do NOT copy its faces, hair or clothes). Pure white background, "
         "no text, no labels, no numbers, no logos, no badges, no brand marks, no shadows on the ground, no visual effects or auras "
         "(effects are added in the game).")
FAKE = "an original, completely fictional comedy character, NOT based on or resembling any real person."
GRID = ("every pose the full body, the same size and scale, well separated with plenty of white space, nothing touching the neighbouring "
        "pose, character FACING LEFT in all upright poses:")
WALK = ("2) walk, left leg forward, right arm forward  3) walk, right leg forward, left arm forward, a calm walking step and NOT a run, "
        "clearly the opposite legs of pose 2")


def minion(who, a, b):
    return (f"{SHEET}\n\nCharacter: {FAKE} {who}\n\nLayout: 4 columns x 3 rows, 10 poses (the last two cells stay empty), {GRID}\n"
            f"Row 1: 1) fighting stance, fists up  {WALK}  4) straight punch, arm fully extended to the left\n"
            "Row 2: 5) hurt, recoiling back, mouth open  6) knocked into the air, falling backward, arms flailing  7) getting up, one hand "
            f"on the ground  8) lying flat on his back, knocked out\nRow 3: 9) {a}  10) {b}")


def boss(who, atk, taunt, sp):
    return (f"{SHEET}\n\nCharacter: a stage boss, {FAKE} {who}\n\nLayout: 4 columns x 3 rows, 12 poses, {GRID}\n"
            f"Row 1: 1) boss fighting stance, confident  {WALK}  4) {atk}\n"
            f"Row 2: 5) {taunt}  6) hurt, recoiling back, mouth open  7) knocked into the air, falling backward, arms flailing  "
            f"8) lying flat on his back, knocked out\nRow 3: 9) {sp[0]}  10) {sp[1]}  11) {sp[2]}  12) {sp[3]}")


T = []


def team(key, name, theme_th, col, items):
    T.append(dict(key=key, name=name, theme=theme_th, col=col, items=[dict(id=f"{key}-{n}", kind=k, th=t, ref=r, text=x) for n, k, t, r, x in items]))


# ---------------------------------------------------------------- chapter 1: new look for the stages that already play
th = "a football ground that has become the kingdom of cartoon red devils. Fun, over-the-top arcade horror, not gory."
li = "deep crimson and orange glow from behind and above, black shadows."
team("manu", "แมนยู", "นรกปีศาจแดง", "#c8202b", [
    ("1-stand", "ฉาก", "ฉาก 1 อัฒจันทร์ปีศาจ", "manu-1-stand.jpg", repaint(th,
     "the roof girders are black iron with hanging chains and curved horns. The lights are iron fire baskets. The stands are full of a crowd of small red devils with little horns and glowing yellow eyes, many holding torches. The red wall along the pitch is dark red stone with small carved grinning devil faces, thin cracks glowing like lava. The strip of grass is scorched dark green with small embers and little flames. The wet concrete floor becomes dark cracked volcanic stone slabs with a few faint glowing cracks. The puddles become dark mirror-like pools reflecting the red light. Instead of rain, drifting embers and ash.", li, "red shirts")),
    ("2-tunnel", "ฉาก", "ฉาก 2 อุโมงค์คุกปีศาจ", "manu-2-tunnel.jpg", repaint(th,
     "the tunnel under the stand is now a devil's dungeon. The plaster walls are dark old stone and brick, the painted red band stays but is worn and scratched by claws. The red steel door is a heavy iron furnace door with fire glowing through its slits. The fire extinguisher boxes hold small burning torches. The pipes along the ceiling are red hot in places and leak steam. The barred archways show a glowing lava river far behind them, with a few pairs of yellow eyes in the dark. The red steel pillars are black iron with horn-shaped tops and chains. The floor is dark stone slabs with iron grates glowing orange from below.", li, "red shirts")),
    ("3-goal", "ฉาก", "ฉาก 3 ลานจอมปีศาจ (สู้บอส)", "manu-3-goal.jpg", repaint(th,
     "the devil king's arena, where the boss is fought. The goal in the middle keeps its exact size and position, but its posts are made of giant curved bone-white horns, and its net is made of thin dark chains. Behind the goal sits a huge carved stone devil head with glowing eyes and an open mouth full of fire, built into the stand. The stands on both sides are full of small red devils with torches, tall flames rising behind the top row. The red wall is dark stone with lava cracks. The pitch is scorched dark green-brown grass with faint white lines still visible, small embers and thin smoke, and the puddles become small dark pools reflecting the fire.", li, "red shirts"))])

th = ("a noisy 1960s rock-and-roll city where everything is about guitars, drums and loud amplifiers. Retro, warm and full of energy, "
      "playful and over the top.")
li = "deep night blue against hot red stage lights and warm yellow light bulbs, a little stage smoke."
team("liverpool", "ลิเวอร์พูล", "เมืองวงร็อกยุค 60", "#a3121f", [
    ("1-street", "ฉาก", "ฉาก 1 ถนนสายดนตรี", "liverpool-1-street.jpg", repaint(th,
     "the brick stadium wall and gates become a street of old brick music clubs at night. The two small doorways are club entrances with striped awnings and rows of glowing light bulbs around them. A giant red electric guitar and a giant vinyl record hang as signs on the wall. The gates are covered with plain coloured gig posters showing only simple shapes and guitar outlines. The street lamps are shaped like old microphones. The houses on the right are a guitar shop and a record shop with warm lit windows. Speakers and instrument cases stand only against the wall. The cobbled street stays flat and wet with soft red reflections.", li, "red shirts")),
    ("2-cellar", "ฉาก", "ฉาก 2 คลับใต้ดิน", "liverpool-2-turnstile.jpg", repaint(th,
     "the turnstile hall becomes a cellar music club under the street. The walls are old brick with curved brick vaults, painted dark red in places. The red steel pillars stay, wrapped in strings of light bulbs and stickers with no writing. The arches with turnstiles become small arched stages with drum kits, stacks of old amplifiers and guitars on stands, glowing red behind. The barred window becomes a jukebox full of coloured lights. The hanging red cloths become red velvet stage curtains and red scarves. Cables run along the foot of the wall. The floor is flat worn stone slabs, dull and dark.", li, "red shirts")),
    ("3-concert", "ฉาก", "ฉาก 3 สนามคอนเสิร์ต (สู้บอส)", "liverpool-3-pitch.jpg", repaint(th,
     "the football ground has become a giant outdoor rock concert. The stand is packed with a wildly cheering crowd in red scarves, arms up, waving plain red flags and small lights. In the middle above the stand rises a huge stage tower made of stacked amplifiers and round loudspeakers, with a gigantic red electric guitar standing upright in front of it like a statue. The floodlights are red and white stage spotlights with clear beams through light smoke. The red boards along the pitch are a long row of red amplifiers with cloth fronts. The grass is mown green, flat and damp, with a few soft red reflections. No musicians and no portraits of people anywhere.", li, "red shirts"))])

th = "a proud military fortress of red-and-white cannons. Grand, tidy and slightly silly, like a toy soldier army, no gore."
li = "late sunset gold and red from the side, long soft shadows, warm torches."
team("arsenal", "อาร์เซน่อล", "ป้อมทหารปืนใหญ่", "#ef4a3a", [
    ("1-gate", "ฉาก", "ฉาก 1 หน้าป้อมปืนใหญ่", "arsenal-1-plaza.jpg", repaint(th,
     "the glass stadium front becomes a huge curved fortress wall of red brick and pale stone with battlements, round towers and rows of black cannons looking out of square openings. The cannon statue in the middle stays in its place, bigger wheels, polished brass bands. The long banners are plain red and plain white cloth. The lamp posts are iron torch holders. Neat pyramids of black cannonballs and sandbags stand only against the wall. The plaza floor is clean pale grey stone paving.", li, "red shirts with white sleeves")),
    ("2-armoury", "ฉาก", "ฉาก 2 โถงคลังอาวุธ", "arsenal-2-hall.jpg", repaint(th,
     "the trophy hall becomes the fortress armoury. The glass cabinets hold polished brass shells, helmets and small model cannons instead of cups. The marble arches lead to dark stone corridors with torches. The busts on the pedestals become busts of moustached toy generals in tall hats. The red walls are deep red panels with crossed ramrods and drums hung on them. The rope barriers stay. The floor keeps its patterned marble but in calmer grey and cream.", li, "red shirts with white sleeves")),
    ("3-parade", "ฉาก", "ฉาก 3 ลานสวนสนาม (สู้บอส)", "arsenal-3-pitch.jpg", repaint(th,
     "the stadium bowl becomes the inside of a giant round fortress. The tiers are stone galleries packed with a crowd of toy-like soldiers in red coats, with small plain red and white flags. Between the tiers runs a row of brass cannons with a little white smoke. The red boards along the pitch are low red brick battlements. On both sides hang long plain red banners. The grass keeps its light and dark stripes, neat and flat like a parade ground.", li, "red shirts with white sleeves"))])

th = "a frozen palace of blue ice guarded by stone lions. Elegant, magical and freezing cold, playful, not gory."
li = "cold moonlight blue with soft turquoise glow inside the ice, a few warm lamps for contrast."
team("chelsea", "เชลซี", "ปราสาทน้ำแข็งสิงโต", "#2f62d8", [
    ("1-gate", "ฉาก", "ฉาก 1 หน้าประตูวังน้ำแข็ง", "chelsea-1-gates.jpg", repaint(th,
     "the brick walls are covered in thick frost and carved blue ice, with long icicles under every ledge. The iron gates are frozen shut inside clear ice. Seated lion statues carved from ice stand on top of the gate posts. The street lamps are ice lanterns with a warm flame inside. The corner pub is a cosy snowed-in inn with glowing yellow windows. Behind the roofs rise the tall crystal towers of an ice palace. Light snow is falling. The street is flat pale frosted stone with thin patches of ice.", li, "royal-blue shirts")),
    ("2-lockers", "ฉาก", "ฉาก 2 ห้องแต่งตัวแช่แข็ง", "chelsea-2-dressing.jpg", repaint(th,
     "the dressing room is frozen over. The wooden lockers are edged with frost and hanging icicles, the blue shirts on their hooks are stiff with ice. The water cooler is a solid block of ice. The board on its stand is a sheet of clear ice with only simple arrows and circles scratched in it. The windows along the top are covered with frost flowers. Two small ice lion heads look down from the wall. Pale cold vapour hangs near the ceiling. The floor is smooth dull blue-grey tiles with a thin layer of frost.", li, "royal-blue shirts")),
    ("3-throne", "ฉาก", "ฉาก 3 สนามท้องพระโรงน้ำแข็ง (สู้บอส)", "chelsea-3-pitch.jpg", repaint(th,
     "the stand becomes the great hall of the ice palace. The rows of seats are carved from ice and filled with a crowd of small round snowmen in blue scarves. The stairways are frozen waterfalls. In the middle above the stand sits a giant roaring lion head carved from glowing blue ice. The roof is a vault of huge icicles. The blue boards along the pitch are blocks of polished ice. The grass is dark green under a light, even dusting of snow.", li, "royal-blue shirts"))])

# ---------------------------------------------------------------- chapter 2 and 3: new stages
OUT, IN, PIT, MAN = "layout-1-outside.jpg", "layout-2-inside.jpg", "layout-3-pitch.jpg", "character-style.jpg"

th = "a crazy candy factory on a dockside, all in blue and white toffee colours. Sweet, sticky and a little sinister."
li = "evening blue sky with warm caramel light from windows and furnaces."
sh = "royal-blue shirts"
team("everton", "เอฟเวอร์ตัน", "โรงงานลูกอมริมท่าเรือ", "#1f4fb0", [
    ("1-dock", "ฉาก", "ฉาก 1 ท่าเรือลูกอม", OUT, fresh(th, "the front of a big brick candy factory beside the docks. Chimneys puff pink and white candyfloss smoke. Giant striped lollipops stand like street lamps. Pipes drip thick golden toffee into barrels. Cranes lift huge wrapped sweets from a cargo boat. Crates of blue and white boiled sweets are stacked only against the wall. The floor is flat grey dock stone with a few shiny syrup puddles.", li, sh)),
    ("2-belt", "ฉาก", "ฉาก 2 สายพานทอฟฟี่", IN, fresh(th, "inside the factory. Along the back wall runs a long conveyor belt carrying wrapped toffees under stamping machines. Big copper pots bubble with caramel, with dials, valves and curly glass tubes full of coloured syrup. Tall jars of sweets fill the shelves. Two round furnace doors glow orange. The floor is clean pale checkered factory tile, dull and flat.", li, sh)),
    ("3-pitch", "ฉาก", "ฉาก 3 สนามลูกกวาด (สู้บอส)", PIT, fresh(th, "a football pitch inside the candy world. The stand behind it is built like a giant open box of chocolates, its rows filled with a crowd of round gummy bears waving blue scarves. In the middle above the stand towers an old stone candy tower with a cone roof of blue icing. A slow waterfall of toffee runs down on each side. The boards along the pitch are blue and white striped candy canes. The grass is normal mown green, flat.", li, sh)),
    ("boss", "บอส", "บอส เจมส์ ทาร์โคตรโหด", MAN, boss("A big, tough, grumpy candy-factory foreman and football defender: tall and wide, thick neck, square jaw with a cleft chin, flat broken nose, huge bushy black eyebrows, shaved head with a blue paper factory cap, big forearms. Plain royal-blue football shirt with white collar, white shorts, a brown leather apron stained with toffee, blue socks, black boots, brown gloves.", "heavy overhead hammer punch down to the left", "taunt: slapping his own chest and roaring with laughter", ("winding up a throw, a big sticky ball of golden toffee held behind his head in one hand", "throwing it, arm fully extended to the left, hand open and empty", "swinging a giant lollipop like a club, horizontal swing to the left", "rage: fists clenched, head back, shouting, whole body tense"))),
    ("minion-a", "ลูกน้อง", "ลูกน้อง คนงานอมยิ้ม", MAN, minion("A chubby candy-factory worker: round face, red cheeks, small nose, thin curly moustache, white baker-style cap, plain royal-blue football shirt with rolled-up sleeves, white apron, white trousers, black boots.", "holding a giant round striped lollipop on a stick high above his head with both hands, ready to smash", "lollipop smashed down to the ground in front of him on the left, body bent forward")),
    ("minion-b", "ลูกน้อง", "ลูกน้อง เด็กส่งลูกอม", MAN, minion("A skinny, quick delivery boy: long thin face, freckles, buck teeth, messy orange hair under a backwards blue cap, plain royal-blue football shirt, blue shorts, white socks, white trainers, a small open bag of sweets on his hip.", "arm pulled back, a handful of round sweets in his hand, one knee up", "sliding tackle along the ground to the left, one leg stretched out, grinning"))])

th = ("a proud old northern river city of coal, iron and giant bridges, black, white and steel grey with glowing furnace orange. "
      "Tough, cold outside and warm inside, a little larger than life.")
li = "cold blue-grey northern night with river mist, against warm orange furnace fire and yellow street lamps."
sh = "black-and-white striped shirts"
team("newcastle", "นิวคาสเซิล", "เมืองถ่านหินสะพานยักษ์", "#3a3f46", [
    ("1-quay", "ฉาก", "ฉาก 1 ริมแม่น้ำใต้สะพานยักษ์", OUT, fresh(th, "a riverside quay at night. A gigantic green-grey steel arch bridge, one huge curve of riveted iron with a tall stone tower at each end, crosses the whole picture behind the buildings. More bridges of different shapes fade away in the river mist behind it. Along the quay stand tall, narrow old stone houses and lively pubs with warm lit windows and blank signs. White seabirds nest on the bridge beams and a few black and white magpies sit on the lamp posts. Coal sacks, ropes and barrels lie only against the wall. The floor is flat, wide grey stone paving, slightly damp.", li, sh)),
    ("2-mine", "ฉาก", "ฉาก 2 เหมืองถ่านหินกับรูปปั้นปีกเหล็กยักษ์", IN, fresh(th, "inside a coal mine that opens into an ironworks. In the middle the back wall is wide open, like a huge cave mouth framed by thick timber, and through it, clearly visible as the main eye-catcher of the picture, a colossal rust-brown steel statue stands on a green hill against a dark blue night sky with the last orange and purple light of sunset glowing low behind it. The statue is a standing winged guardian seen from the front: a tall slim body made of vertical steel ribs, feet together, and two enormously wide, straight, flat wings held out level to the left and right like aeroplane wings, with evenly spaced ribs along them. Its smooth simple head is a magpie's head with a short beak. The whole statue including both wing tips fits inside the opening. Tiny trees on the hill show how gigantic it is. On both sides of the opening, dark coal walls held up by thick wooden beams, with small seams of coal glittering in the lamp light. Coal wagons stand against the side walls. On the far left a big furnace with a glowing orange mouth, on the far right a half-built ship's bow of riveted steel plates with a few sparks. Miners' lamps hang in a row, and a small yellow canary sits in a cage. Black-and-white scarves hang on hooks. The floor is flat packed dark grey stone with a little coal dust near the wall.", li, sh)),
    ("3-pitch", "ฉาก", "ฉาก 3 สนามใต้ปราสาท (สู้บอส)", PIT, fresh(th, "a football pitch on top of the hill in the middle of the city. The high stand is packed with a wildly cheering crowd in black-and-white scarves, waving plain black and white flags. In the middle above the stand rises a massive square medieval stone castle keep with a tower at each corner and fires burning on the roof. On top of the keep sits a gigantic living black and white magpie with bright eyes and its wings half open. The huge steel arch bridge stretches behind the stand on both sides. The boards along the pitch are plain black and white panels. The grass is mown green, flat.", li, sh)),
    ("boss", "บอส", "บอส แดน ตัวเบิ้ม หัวหน้าอู่ต่อเรือ", MAN, boss("A gigantic, extremely tall and long-legged shipyard foreman and football defender, a gentle-looking giant with a mean streak: long rectangular face, very long chin, tiny eyes close together, big ears, short flat blond hair under a flat grey cloth cap, long arms, huge hands in thick brown leather work gloves and huge steel-toed black boots. Black-and-white vertically striped football shirt with rolled-up sleeves, black shorts, black socks, a heavy leather tool belt.", "very long straight punch to the left, arm fully extended", "taunt: looking down with one hand shading his eyes, as if searching for someone tiny", ("one knee lifted very high, ready to stomp, arms out for balance", "stomping the ground with great force, body low, boot flat on the ground", "leaping dive to the left with both arms stretched wide like a bridge", "rage: arms raised, fists clenched, roaring at the sky, cap flying off"))),
    ("minion-a", "ลูกน้อง", "ลูกน้อง คนงานเหมือง", MAN, minion("A tough old coal miner: short and very broad, thick grey moustache, big round nose, coal-smudged cheeks, dented metal helmet with a round lamp on the front, black-and-white vertically striped football shirt under dark grey dungarees, heavy brown boots, a black-and-white scarf tied round his neck.", "swinging a coal shovel up over his shoulder with both hands, ready to strike", "coal shovel swung flat to the left at full stretch, body twisted")),
    ("minion-b", "ลูกน้อง", "ลูกน้อง หนุ่มไม่กลัวหนาว", MAN, minion("A party lad who never wears a coat even in snow: stocky, proud round belly, bare arms with goose bumps, bright red nose and ears from the cold, gelled spiky brown hair, gap-toothed grin, a tight sleeveless black-and-white vertically striped football top, thin white trousers, shiny black shoes.", "flexing both bare arms proudly, chest out, big grin", "running belly bump to the left, stomach leading, arms thrown back"))])

th = "a haunted alley of black cats under a full moon. Spooky, mysterious and funny, with a touch of red lantern light."
li = "huge pale full moon behind, deep violet and black shadows, red paper lantern glow."
sh = "red-and-white striped shirts"
team("sunderland", "ซันเดอร์แลนด์", "ตรอกแมวดำผีสิง", "#e0453a", [
    ("1-alley", "ฉาก", "ฉาก 1 ตรอกแมวดำ", OUT, fresh(th, "a narrow row of crooked old brick houses with crooked chimneys and laundry lines. Black cats with glowing yellow eyes sit on walls, window sills and bins. Red lanterns hang across the street. Cat-shaped shadows are thrown on the walls. An enormous full moon stands low behind the roofs. Overflowing bins and fish bones lie only against the wall. The floor is flat damp dark cobblestone, quiet.", li, sh)),
    ("2-shrine", "ฉาก", "ฉาก 2 ศาลเจ้าแมว", IN, fresh(th, "inside an old wooden hall that belongs to the cats. Rows of small cat statues with one paw raised fill the shelves, with candles and bowls of fish. Tall scratched pillars wrapped in rope like giant scratching posts. Round paper windows show the moon and the shadow of a passing cat. Red cushions and balls of wool lie against the wall. Two dark doorways have yellow eyes shining inside. The floor is flat dark polished wood, dull.", li, sh)),
    ("3-pitch", "ฉาก", "ฉาก 3 สนามใต้พระจันทร์ (สู้บอส)", PIT, fresh(th, "a football pitch at night. The stand is packed with a crowd of black cats with yellow eyes and red-and-white scarves. In the middle above the stand sits a gigantic black stone cat statue with glowing eyes and one raised paw, the full moon exactly behind its head like a halo of light. Red lanterns hang in rows on both sides. The boards along the pitch are plain red and white panels. The grass is dark mown green, flat, with soft moonlight.", li, sh)),
    ("boss", "บอส", "บอส แกรนิต หัวหิน", MAN, boss("A stubborn football midfielder whose body is partly turned to stone: medium height, very wide and heavy, square head with a flat top, tiny frowning eyes, big square nose, short black hair like a brush, grey granite plates covering his forehead, shoulders, forearms and shins, with a few cracks. Red-and-white vertically striped football shirt, black shorts, black socks, black boots.", "powerful stone-fist hook to the left", "taunt: arms crossed, standing like a statue, one eyebrow raised", ("guard: curled up behind his crossed stone forearms, completely closed like a rock", "headbutt charge to the left, body low, stone forehead leading", "both stone fists raised high above his head, ready to slam the ground", "rage: stone plates cracked and partly broken off, shouting, fists clenched"))),
    ("minion-a", "ลูกน้อง", "ลูกน้อง แฟนบอลหูแมว", MAN, minion("A lively fan who thinks he is a cat: lean and flexible, triangular face, big green eyes, painted whiskers on his cheeks, spiky black hair, a headband with black cat ears, a long black toy tail, red-and-white vertically striped football shirt, black shorts, black socks, red trainers, black gloves with small claws.", "crouched very low on all fours like a cat ready to jump, tail up", "leaping through the air to the left with both clawed hands forward, scratching")),
    ("minion-b", "ลูกน้อง", "ลูกน้อง ป้าทาสแมว", MAN, minion("A fierce middle-aged cat lady: short and sturdy, round glasses, grey curly hair in a bun, red lipstick, frown, red-and-white vertically striped football shirt, long black skirt with cat hair on it, pink slippers, a big black cat sitting on her shoulder. She is a woman in every pose, and in the lying pose the cat is not shown.", "holding the black cat up with both hands above her head, ready to throw it, the cat looking bored", "swinging a big frying-pan-sized cat food tin to the left with one hand"))])

th = "the grand mansion of a storybook villain, in claret red, pale blue and gold. Rich, dramatic and full of traps, playful, not gory."
li = "warm chandelier gold against stormy blue night, deep claret shadows."
sh = "claret shirts with light-blue sleeves"
team("villa", "วิลล่า", "คฤหาสน์วายร้าย", "#7b1f3f", [
    ("1-garden", "ฉาก", "ฉาก 1 หน้าคฤหาสน์", OUT, fresh(th, "the front of a huge dark mansion at night with pointed roofs, many lit windows and a grand double door. Tall iron gates, clipped hedges in the shape of standing lions, and stone lion statues rearing up on both sides. Lightning far behind the roofs. Ravens on the chimneys. The floor is a flat, wide driveway of pale grey stone slabs, wet but calm.", li, sh)),
    ("2-hall", "ฉาก", "ฉาก 2 โถงประตูกล", IN, fresh(th, "a grand mansion hall with claret wallpaper, golden frames and a big crystal chandelier. The painted portraits show only silly moustached lions in suits. A bookcase stands half open, showing a secret passage. A suit of armour, a grandfather clock and a fireplace with blue fire stand against the wall. Small signs of traps: a rope and pulley, a trapdoor lever, a cage hanging near the ceiling. The floor is flat dull checkered marble in grey and cream.", li, sh)),
    ("3-pitch", "ฉาก", "ฉาก 3 สนามหลังคฤหาสน์ (สู้บอส)", PIT, fresh(th, "a football pitch in the mansion's own private theatre. The stand is made of velvet theatre balconies with gold edges, filled with a crowd of elegant guests in masks and claret and pale-blue clothes. In the middle above the stand stands a gigantic golden statue of a rearing lion holding a cane, between heavy claret curtains. Chandeliers hang on both sides. The boards along the pitch are claret and pale-blue panels with gold trim. The grass is mown green, flat.", li, sh)),
    ("boss", "บอส", "บอส จอห์น แม็กก้น", MAN, boss("A vain villain and football midfielder with a comically enormous, muscular bottom: medium height, slim waist, very big hips and backside, thick thighs, small round head, curled-up thin moustache, pointed little goatee, slicked-back brown hair, one eyebrow up. Claret football shirt with light-blue sleeves, white shorts stretched tight, light-blue socks, black boots, a short claret velvet cape.", "elegant spinning back-kick to the left", "taunt: back turned, looking over his shoulder, patting his own backside with a smug smile", ("winding up a hip attack, hips pulled far back, arms out", "hip bump: flying backwards to the left, giant backside leading, arms and legs trailing", "jumping high to sit down on someone, legs forward, backside down, arms up", "rage: cape torn, hair messy, stamping one foot and pointing to the left"))),
    ("minion-a", "ลูกน้อง", "ลูกน้อง พ่อบ้าน", MAN, minion("A stiff, snobbish butler: tall and thin, long face, big hooked nose, half-closed eyes, thin grey hair combed over a bald head, claret tailcoat over a light-blue waistcoat, white gloves, grey striped trousers, shiny black shoes.", "throwing a round silver tray to the left like a flying disc, arm extended, hand open", "bowing deeply to the left with one arm out, a trick: his head is about to hit someone")),
    ("minion-b", "ลูกน้อง", "ลูกน้อง บอดี้การ์ด", MAN, minion("A huge bodyguard: very wide shoulders, tiny head with a flat-top haircut, square dark glasses, no neck, small mouth, tight claret suit jacket over a light-blue shirt, claret trousers, black shoes, curly wire at his ear.", "bear-hug grab, both arms wrapped tightly around an invisible person in front of him (leave the space empty), gritted teeth", "big shoulder charge to the left, body low, shoulder leading"))])

th = "a golden cock-fighting arena for giant roosters, in white, navy and gold. Noisy, proud and over the top, no animal is hurt."
li = "strong golden spotlights from above against deep navy night."
sh = "white shirts and navy shorts"
team("spurs", "สเปอร์ส", "สังเวียนไก่ทอง", "#1c2a55", [
    ("1-farm", "ฉาก", "ฉาก 1 ทางเข้าสังเวียน", OUT, fresh(th, "the outside of a round golden arena built like an enormous chicken coop. Tall wooden gates with golden bars, straw roofs, weather vanes shaped like roosters, navy cloth awnings and strings of light bulbs. Proud white roosters stand on the fences. Haystacks, egg baskets and grain sacks lie only against the wall. The floor is flat packed pale earth with a little scattered straw.", li, sh)),
    ("2-coop", "ฉาก", "ฉาก 2 โรงเพาะไก่นักสู้", IN, fresh(th, "a training hall for fighting roosters. The back wall is full of wooden nesting boxes with hens looking out, golden eggs glowing under lamps, small punch bags, tiny dumb-bells and a boxing bell. Navy curtains and golden beams. Empty trophy shelves covered with cobwebs. Two big round doors with wooden bars. The floor is flat dull wooden boards with a little straw near the wall.", li, sh)),
    ("3-ring", "ฉาก", "ฉาก 3 สนามไก่เดือยทอง (สู้บอส)", PIT, fresh(th, "a football pitch inside the golden arena. The steep round stand is packed with a crowd of white chickens in navy scarves, flapping. In the middle above the stand stands a gigantic golden rooster statue balancing on a golden football, chest out, spurs shining. Golden spotlights hang on both sides. The boards along the pitch are plain navy with a gold edge. The grass is mown green, flat, with a few white feathers.", li, sh)),
    ("boss", "บอส", "บอส มิคกี้ ฟาน เดอ วิ่ง", MAN, boss("A super-fast, very lean football defender who runs like a racing rooster: long thin legs with huge calf muscles, small upper body, long neck, narrow face with a big beak-like nose, wild wide-open eyes, tall swept-back bright blond hair shaped like a rooster's comb. Plain white football shirt, navy shorts, white socks, golden boots with a small golden spur at each heel.", "fast jumping kick to the left with the golden spur leading", "taunt: running on the spot, hands on hips, chest out like a rooster", ("sprinter's start: crouched low, both hands on the ground, facing left", "full-speed sprint to the left, body leaning far forward, legs stretched wide", "sudden braking skid, body leaning back, one foot forward", "rage: neck stretched, arms bent like wings, crowing loudly at the sky"))),
    ("minion-a", "ลูกน้อง", "ลูกน้อง แฟนบอลหงอนไก่", MAN, minion("A hot-headed fan who acts like a rooster: round belly, thin legs, puffed-out chest, red face, double chin that wobbles, a red rubber rooster comb hat, plain white football shirt, navy shorts, yellow socks, navy trainers with small golden spurs.", "jumping up with both knees bent to his chest, arms flapping like wings", "flying double kick to the left, both feet with spurs forward")),
    ("minion-b", "ลูกน้อง", "ลูกน้อง คนเลี้ยงไก่", MAN, minion("A tall, wiry chicken farmer: sunburnt long face, stubble, straw in his mouth, wide straw hat, plain white football shirt under navy dungarees, brown rubber boots, a basket of eggs hanging on his left arm.", "arm pulled back, holding one white egg, ready to throw, eyes narrowed", "throwing the egg to the left, arm fully extended, hand open and empty"))])

th = "a golden flying ship sailing on a sea of clouds, in sky blue, white and gold. Dreamy, very rich and a little ridiculous."
li = "bright high-altitude sunlight, sky-blue shadows, warm shine on the gold."
sh = "sky-blue shirts"
team("city", "ซิตี้", "เรือทองลอยฟ้า", "#4fa3dc", [
    ("1-harbour", "ฉาก", "ฉาก 1 ท่าเรือเหนือเมฆ", OUT, fresh(th, "a harbour in the sky. White marble buildings with golden domes stand on floating islands, joined by golden bridges. Sailing ships with pale-blue sails float among the clouds. Lamp posts are golden with crystal globes. Open chests of gold coins and golden ropes lie only against the wall. Clouds roll behind the railings. The floor is a flat pale grey stone quay.", li, sh)),
    ("2-cabin", "ฉาก", "ฉาก 2 ห้องสมบัติในเรือ", IN, fresh(th, "a luxurious hall inside the golden ship. Curved white wooden walls with golden ribs, large round windows with clouds passing outside, a golden ship's wheel, maps with no writing, telescopes, chandeliers shaped like anchors. Glass cabinets overflow with shiny cups. Heaps of coins and jewel boxes lie against the wall. Pale-blue velvet curtains. The floor is flat pale wooden decking, dull.", li, sh)),
    ("3-deck", "ฉาก", "ฉาก 3 สนามบนดาดฟ้าเรือ (สู้บอส)", PIT, fresh(th, "a football pitch on the deck of the giant flying ship. The stand is made of golden decks and balconies, filled with a crowd of rich sailors in sky-blue and white clothes and gold hats. In the middle above the stand rises the ship's huge main mast with enormous pale-blue sails and a golden ship's figurehead. Open sky and towering clouds are visible on both sides. The boards along the pitch are a white ship's rail with gold trim. The grass is mown green, flat.", li, sh)),
    ("boss", "บอส", "บอส เออร์ลิ่ง ฮาลั่น", MAN, boss("A giant, joyful viking football striker: enormous and muscular, wide back, big round nose, tiny blue eyes, rosy cheeks, thick braided ginger beard, two long ginger braids under a golden helmet with small wings, gap between his front teeth. Plain sky-blue football shirt with white fur on the shoulders, white shorts, sky-blue socks, golden boots, wide leather belt.", "massive volley kick to the left, kicking leg fully extended", "taunt: sitting cross-legged on the ground, eyes closed, calm meditation pose", ("deep breath: chest swollen, head pulled back, cheeks full, fists at his sides", "gigantic shout to the left: body leaning forward, mouth wide open, arms thrown back", "flying header to the left, body horizontal, golden helmet leading", "rage: beating his chest with both fists, roaring at the sky"))),
    ("minion-a", "ลูกน้อง", "ลูกน้อง ลูกเรือเศรษฐี", MAN, minion("A spoiled rich sailor: plump, tiny feet, double chin, monocle, small curled blond moustache, golden captain's hat, plain sky-blue football shirt under an open white jacket with gold buttons, white shorts, white knee socks, golden shoes, a fat purse on his belt.", "arm pulled back, a fistful of gold coins in his hand, smug smile", "throwing the coins to the left, arm fully extended, hand open and empty")),
    ("minion-b", "ลูกน้อง", "ลูกน้อง กะลาสีถือไม้พาย", MAN, minion("A strong deck sailor: lean and muscular, tanned, square face, broken nose, small gold earring, sky-blue bandana, sleeveless sky-blue and white horizontally striped football shirt, rolled-up white trousers, bare feet.", "holding a long wooden oar back over his shoulder with both hands, ready to swing", "wide swing of the oar to the left, both arms extended, body twisted"))])

th = "the secret control room of the video referee, the final stage of the game. A cold high-tech villain's lair with a comic, bureaucratic feel."
li = "dark room lit by cold blue screens, with flashing red alarm lamps."
team("var", "ห้อง VAR", "ฉากปิดเกม", "#20242c", [
    ("1-room", "ฉาก", "ฉากห้อง VAR (สู้บอสตัวสุดท้าย)", IN, fresh(th, "the whole back wall is covered with a huge curved bank of video screens in different sizes. The screens show only simple pictures: a football pitch from above, coloured lines across the grass, a blurred boot, a ball, static noise. In the middle is one giant screen with a big glowing red rectangle shape on it. In front of the wall stands a long control desk with buttons, levers, coffee cups and rolls of paper. Thick cables run along the walls to two heavy steel doors. Giant whistles and stacks of plain red and yellow cards are displayed in glass tubes. The floor is flat dark grey metal plates, dull.", li, "black shirts and in club colours")),
    ("boss", "บอส", "บอสใหญ่ มิสเตอร์ปรี๊ด", MAN, boss("The final boss, an evil, self-important football referee: tall and thin with a small pot belly, very long bony fingers, egg-shaped bald head with two tufts of black hair above the ears, huge silver whistle in his mouth, thick round glasses, pencil moustache, enormous eyebrows. Plain black referee shirt with a yellow collar and yellow cuffs, black shorts, black socks with a yellow line, shiny black boots, a headset on one ear, a belt full of plain red and yellow cards.", "slashing to the left with a plain red card held like a blade", "taunt: drawing a rectangle in the air with both index fingers", ("arm pulled back across his chest holding a fan of plain red cards, ready to throw", "throwing the cards to the left, arm fully extended, hand open and empty", "blowing his whistle with full force, cheeks swollen, face red, leaning to the left", "rage: glasses cracked, hair wild, holding a plain red card high in one hand and a yellow one in the other"))),
    ("minion-a", "ลูกน้อง", "ลูกน้อง ผู้ช่วยกรรมการถือธง", MAN, minion("An over-serious assistant referee: short, skinny, very straight back, big ears, thin neck with a large Adam's apple, neat side parting, plain black referee shirt with yellow cuffs, black shorts pulled up very high, black socks, black boots, holding a small plain yellow and red checkered flag on a stick in his right hand in every upright pose.", "flag raised straight up above his head, standing to attention, mouth open shouting", "whipping the flag to the left like a sword, long lunge")),
    ("minion-b", "ลูกน้อง", "ลูกน้อง ช่างคุมจอ", MAN, minion("A tired video-room technician: pale, round shoulders, dark rings under his eyes, messy brown hair, big headphones, plain grey polo shirt with yellow trim, black trousers, white trainers, a loop of black cable over his shoulder.", "swinging a long black cable with a plug above his head like a lasso", "cracking the cable like a whip to the left, arm extended"))])


# ---------------------------------------------------------------- special foes that can turn up in any stage (Thai football life)
def special(who, a, b, c, d):
    return minion(who, a, b).replace("10 poses (the last two cells stay empty)", "12 poses") + f"  11) {c}  12) {d}"


STAND = (
    "Pixel-art sprite sheet for a 2D side-scrolling beat 'em up (16-bit arcade style). Two pictures are attached. Picture 1 is a sprite sheet: "
    "use it ONLY for art style, line thickness and proportions. Picture 2 is a photo: use it for the outfit, the accessories, the crossed-arms "
    "pose and the cheerful mood, and turn it into an exaggerated cartoon character with a simplified comic face, not a realistic portrait. "
    "Pure white background, no text, no letters, no numbers, no logos, no club badge, no sports-brand mark, no shadows, no glow and no visual "
    "effects (they are added in the game).\n\n"
    "Character: a guardian spirit that floats behind its owner and argues about football statistics. Navy-blue cap worn backwards, black "
    "rectangular glasses that shine, a big confident smile, a plain long-sleeved football shirt with wide black and white vertical stripes, navy "
    "collar and navy cuffs. Remove the badge and the brand mark from the shirt. Larger than life and heroic: very broad shoulders, big arms, small "
    "golden shoulder plates shaped like bar charts, white gloves. Below the waist there are no legs: the body narrows into a curling teal ghost "
    "tail. Solid colours, not transparent.\n\n"
    "Layout: 3 columns x 2 rows, 6 poses, the same size and scale, well separated with plenty of white space, nothing touching the neighbouring "
    "pose, character FACING LEFT:\n"
    "Row 1: 1) floating proudly with arms crossed, big smile  2) pointing far to the left with one stiff arm, mouth open, arguing  3) holding up a "
    "large blank white board with a simple rising red line on it and tapping it with one finger\n"
    "Row 2: 4) powerful straight punch to the left, arm fully extended, glasses shining  5) pushing up his glasses with one finger, smug smile  "
    "6) shocked, glasses crooked, mouth open, arms thrown up")

TV_STAND = (
    "Pixel-art sprite sheet for a 2D side-scrolling beat 'em up (16-bit arcade style). Two pictures are attached. Picture 1 is a sprite sheet: "
    "use it ONLY for art style, line thickness and proportions. Picture 2 is a photo: use it ONLY for the clothes, the hair colour and the "
    "friendly mood of the person in front, and invent a new exaggerated cartoon character with a simplified comic face. It must NOT be a "
    "portrait: nobody should recognise the person. Ignore everything in the background of the photo. Pure white background, no text, no "
    "letters, no numbers, no logos, no club badge, no sports-brand mark, no shadows, no glow and no visual effects.\n\n"
    "Character: an over-optimistic TV football presenter who believes his team will win the league every single year. Very big round head, "
    "huge puffy glossy black hair swept up like a wave, thick happy eyebrows, tiny sparkling eyes, round pink cheeks, an enormous grin that "
    "is far too wide. Black tracksuit jacket with a stand-up collar, one thin plain red line down each sleeve and four red Chinese knot "
    "buttons down the front. The chest is completely plain. A small microphone is clipped to the collar. He is drawn ONLY FROM THE WAIST UP, "
    "cut off in a straight horizontal line at the waist, no legs, because he will be placed inside a television screen in the game.\n\n"
    "Layout: 4 columns x 2 rows, 8 poses, the same size and scale, well separated with plenty of white space, nothing touching the "
    "neighbouring pose, character turned slightly TO THE LEFT:\n"
    "Row 1: 1) hands folded in front of him, big smile, calm  2) talking excitedly, one open hand held out to the left  3) pointing far to the "
    "left with one stiff arm, mouth open, arguing  4) laughing out loud with closed eyes, one hand on his belly\n"
    "Row 2: 5) cheering wildly, both fists up in the air, mouth wide open  6) shocked, hair standing on end, mouth open, both hands on his "
    "cheeks  7) covering his eyes with one hand, ashamed  8) begging with both palms pressed together, crying")

TV_SET = (
    "Pixel-art sprite sheet for a 2D side-scrolling beat 'em up (16-bit arcade style, same style and line thickness as the attached reference "
    "sheet; use the reference ONLY for art style, do NOT copy its characters). Pure white background, no people, no text, no letters, no "
    "numbers, no logos, no brand mark, no shadows on the ground, no glow.\n\n"
    "Object: one chubby old-fashioned television set from the 1980s, seen straight from the front: glossy red case with rounded corners and "
    "black trim, two round golden knobs and a small speaker grille in a narrow strip on the right side, two short silver aerials on top "
    "forming a V, small black feet. The large screen takes up most of the front, is a rounded rectangle a little wider than high, and is "
    "completely flat plain dark blue with nothing on it.\n\n"
    "Layout: 3 columns x 2 rows, 6 pictures of the SAME television, exactly the same size and the same front view in every cell, well separated "
    "with plenty of white space:\n"
    "Row 1: 1) switched on, plain dark-blue screen  2) screen full of black and white static noise  3) switched off, plain black screen\n"
    "Row 2: 4) damaged: big white cracks across the dark-blue screen, one aerial bent  5) badly broken: screen smashed with a black hole in the "
    "middle, case dented, aerials hanging down  6) blown to pieces: the parts of the television (case pieces, knobs, aerials, bits of glass) "
    "flying apart, all inside the same cell")


team("extra", "ตัวพิเศษโผล่ได้ทุกด่าน", "คนที่แฟนบอลไทยอยากตื้บ", "#7a3cc2", [
    ("keyboard-troll", "ตัวพิเศษ", "เกรียนคีย์บอร์ด", MAN, special("A Thai keyboard troll who is only brave online: skinny, hunched teenager with light-tan skin, greasy black bowl-cut hair over his eyes, dark rings under the eyes, smug crooked grin, big glowing green gaming headset, oversized plain purple hoodie with the sleeves too long, grey shorts, white socks in rubber flip-flops. He carries a big black gaming keyboard with rainbow-coloured blank keys in every upright pose.", "typing furiously on the keyboard held on his left forearm, wicked laughing face", "swinging the keyboard flat to the left with both hands like a bat, body twisted", "cowardly pose: hiding his face behind the keyboard, knees shaking, sweating", "running away in panic, FACING RIGHT in this pose only, looking back over his shoulder, keyboard hugged to his chest")),
    ("keyboard-coach", "ตัวพิเศษ", "โค้ชคีย์บอร์ด", MAN, special("A Thai armchair football coach who has never coached anyone: middle-aged, tan skin, big round belly, comb-over black hair, thick moustache, small square glasses low on his nose, a whistle round his neck, a formal black suit jacket and red tie worn over a white vest, blue checked boxer shorts, bare hairy legs, brown sandals. A white computer keyboard hangs from a strap round his neck like a snack seller's tray in every upright pose.", "pointing far to the left with one stiff arm and shouting orders, other hand on the keyboard", "smashing the keyboard down to the left with both hands, body bent forward", "thinking pose: stroking his chin with closed eyes, very proud of himself", "both hands on his head in despair, mouth wide open, as if his plan has just failed")),
    ("news-anchor", "ตัวพิเศษ", "พิธีกรข่าวกีฬา", MAN, special("A Thai TV sports news presenter who gets far too excited: slim, tan skin, very shiny black side-parted hair like a helmet, huge gleaming white teeth, thick stage make-up, bright turquoise suit jacket, white shirt and orange bow tie on top, but only plain orange football shorts, long socks and black leather shoes below, because nobody sees his legs behind the desk. He holds a big silver microphone with a plain orange foam ball in his right hand in every upright pose.", "shouting into the microphone, leaning far forward, free arm thrown up, eyes wide with excitement", "whirling the microphone on its long black cable to the left, arm fully extended, the cable stretched out straight", "arm pulled back, a thick bundle of blank white script papers in his free hand, ready to throw", "throwing the papers to the left, arm fully extended, hand open and empty")),
    ("celebrity-fan", "ตัวพิเศษ", "ดาราแฟนบอล", MAN, special("A vain Thai soap-opera star who only goes to football to be photographed: tall, slim, fair skin, perfectly styled wavy brown hair, huge dark sunglasses, sparkling white smile, spotless white football shirt with the collar turned up under a shiny gold bomber jacket, tight white trousers, gold trainers, and a brand-new green scarf with the shop tag still hanging from it.", "holding a phone at arm's length to the left for a selfie, chin up, other hand making a V sign", "snobbish slap to the left with the back of his hand, head turned away, scarf flying", "fake crying like in a soap opera, one hand on his forehead, leaning back dramatically", "blowing a kiss to the left with one hand, one knee bent")),
    ("ex-player", "ตัวพิเศษ", "อดีตนักเตะปากแจ๋ว", MAN, special("A retired Thai club footballer turned loud TV critic who thinks everything was better in his day: about fifty-five, dark tan skin, once athletic but now with a round belly, grey curly mullet, thick grey sideburns, gold front tooth, a tight faded old-fashioned plain maroon football shirt with a wide white collar that no longer covers his belly, very short white 1980s shorts, bandaged knees, old black football boots.", "wagging one finger to the left, other hand on his hip, mouth wide open lecturing", "old-school sliding tackle along the ground to the left, one leg stretched out, both hands up as if innocent", "holding his aching lower back with both hands, bent forward, face in pain", "powerful old-style toe-poke kick to the left, kicking leg fully extended")),
    ("ex-national", "ตัวพิเศษ", "อดีตทีมชาติปากแจ๋ว", MAN, special("A retired Thai national-team star who reminds everyone of it all the time: about forty-five, tan skin, lean and upright, square jaw, slicked-back black hair with a white streak, thin goatee, a plain navy-blue tracksuit jacket with gold trim wide open over a plain navy football shirt, navy shorts, white socks pulled up high, silver boots, a dozen round gold medals hanging round his neck, a plain gold captain's armband.", "standing to attention, chest out, one fist on his heart, eyes closed, extremely proud", "swinging a bunch of his medals by their ribbons to the left like a flail, arm fully extended", "flying header to the left, body horizontal in the air, arms back, medals trailing", "kissing one of his medals, one eyebrow raised, looking down on everyone")),
    ("stats-guru", "ตัวพิเศษ", "เซียนสถิติ (ตัวคน)", MAN, special("A Thai office worker who argues about football only with statistics: about thirty-five, tan skin, slightly overweight, tired eyes with bags, neat side-parted black hair, light-blue long-sleeved office shirt with rolled-up sleeves and sweat patches, loosened dark-red tie, a blank white staff card on a lanyard, grey suit trousers, brown leather shoes, a black laptop bag across his body. He holds an open silver laptop on his left forearm in every upright pose.", "summoning pose: legs wide apart, body bent back dramatically, right hand spread open in front of his face, left arm pointing down behind him", "slamming the closed laptop to the left with both hands, body twisted", "typing very fast on the laptop, grinning, one finger pointing up as if he has found proof", "in shock, laptop dropped, both hands on his cheeks, mouth wide open")),
    ("stats-stand", "ตัวพิเศษ", "เซียนสถิติ (ตัวสแตนด์) แนบ 2 ภาพ: ภาพนี้ กับรูปถ่ายที่ส่งมา", MAN, STAND),
    ("tv-uncle", "ตัวพิเศษ", "ลุงรีโมต (เจ้าของสแตนด์ทีวี)", MAN, special("A Thai uncle who lives in front of his television and believes everything it says: about sixty, tan skin, short and stocky with a big round belly, thin grey hair standing up at the back, bushy grey eyebrows, sleepy eyes, a plain bright red football shirt that is too tight, a red and white checked Thai loincloth tied round his waist as a belt, loose khaki knee-length shorts, bare hairy legs, blue rubber flip-flops. He holds a ridiculously large black television remote control with plain coloured buttons, as long as his forearm, in his right hand in every upright pose.", "summoning pose: legs wide apart, body bent back dramatically, the remote control pointed high up into the air behind him, other hand spread open in front of his face", "swinging the remote control hard to the left like a club, arm fully extended, body twisted", "pointing the remote control straight to the left and pressing it wildly with his thumb, shouting", "in shock, the remote control broken in two in his hands, mouth wide open")),
    ("tv-stand", "ตัวพิเศษ", "สแตนด์ในทีวี (ตัวพิธีกร) แนบ 2 ภาพ: ภาพนี้ กับรูปถ่ายที่ส่งมา", MAN, TV_STAND),
    ("tv-set", "ตัวพิเศษ", "ตัวเครื่องทีวี", MAN, TV_SET)])


# ---------------------------------------------------------------- the hero's transformed looks: one per kit, three sheets each
FORM_POSES = {
    "a": ("fighting", "1) fighting stance, fists up  2) straight left punch, arm fully extended to the right  3) heavy right cross, body "
          "twisted, arm fully extended to the right\nRow 2: 4) rising uppercut, fist high above the head  5) one knee driven up high in front "
          "6) powerful side kick, leg fully extended to the right at chest height"),
    "b": ("special", "1) gathering power: feet wide apart, both fists clenched at the hips, head slightly down, screaming  2) both palms "
          "thrust forward to the right as if firing an energy blast  3) blocking, both forearms crossed in front of the face\nRow 2: 4) jumping "
          "straight up, knees bent, both feet off the ground  5) flying kick in mid-air, leg fully extended to the right  6) hit in the body, "
          "bent backwards to the left, still on his feet"),
    "d": ("transformation", "1) NOT transformed yet, in his normal clothes from picture 1: feet wide apart, one arm thrown up diagonally to "
          "the right with a flat hand, the other fist at his belt, shouting  2) half transformed: the armour is just forming on his body, his "
          "face still partly visible, both fists clenched  3) fully transformed, proud heroic landing pose, one arm stretched out to the right  "
          "4) standing upright, one hand on his hip, beckoning with one finger, come here\nRow 2: 5) sprinting to the right, body leaning far "
          "forward  6) low sliding tackle to the right, one leg stretched out along the ground  7) flying kick high in the air, leg fully "
          "extended to the right  8) victory: standing upright, one finger pointing straight up at the sky"),
    "c": ("walk", "one complete walking cycle in 6 steps, fists up in a fighting guard, upper body almost still: 1) left foot far in front, heel "
          "touching  2) left foot flat, right leg passing  3) right knee swinging forward\nRow 2: 4) right foot far in front, heel touching  "
          "5) right foot flat, left leg passing  6) left knee swinging forward. Poses 1 and 4 must clearly have opposite legs in front")}


def form(look, keep, n):
    kind, poses = FORM_POSES[n]
    if "power-up" in look:  # no armour and no belt on this one
        poses = poses.replace("one arm thrown up diagonally to the right with a flat hand, the other fist at his belt, shouting",
                              "knees bent, both fists clenched at his hips, screaming, short dark hair").replace(
                              "the armour is just forming on his body, his face still partly visible, both fists clenched",
                              "same crouch, sleeves tearing, muscles swelling, his short hair standing up, half dark and half golden")
    if "parasite" in look:  # it takes him, he does not put it on
        poses = poses.replace("feet wide apart, one arm thrown up diagonally to the right with a flat hand, the other fist at his belt, shouting",
                              "feet wide apart, knees bent, both arms held out to the sides with spread fingers, head thrown back, shouting").replace(
                              "the armour is just forming on his body, his face still partly visible, both fists clenched",
                              "same stance, navy muscle fibres have covered half of his body and the first shell plates are growing out of them, half of "
                              "his face is still free, one eye wide open")
    two = "" if n == "a" else (" Picture 2 is the finished first sheet of the transformed look: copy its look, colours, size and proportions "
                               "EXACTLY.")
    return ("Pixel-art sprite sheet for a 2D side-scrolling beat 'em up (16-bit arcade style). " +
            ("The attached picture shows" if n == "a" else "Picture 1 shows") + " the hero in his normal clothes: keep exactly the same pixel-art "
            "style, line thickness, stocky proportions and body size, but draw him TRANSFORMED as described below." + two +
            " Pure white background, no text, no numbers, no logos, no club badge, no brand marks, no shadows on the ground, and NO glow, flames, "
            "lightning or aura (effects are added in the game).\n\n"
            "Transformed look: an ORIGINAL design. It must not copy or resemble any existing character, armour or costume from anime, manga, film, "
            f"television or games. {look}\n{keep}\n\n"
            f"Layout: {'4 columns x 2 rows, 8' if n == 'd' else '3 columns x 2 rows, 6'} poses, full body, exactly the same size and scale in every cell, well separated with plenty of white "
            f"space, nothing touching the neighbouring pose, character FACING RIGHT in all poses:\nRow 1: {poses}.")


FACE = "Keep from the attached picture: his face, angry thick eyebrows, "
FORMS = [
    ("oni", "เกราะอสูรเพลิง (ปีศาจแดง)", "hero-1.jpg",
     "Football-demon samurai armour: layered crimson lacquered plates with thick black cords and dull gold edges, wide square shoulder guards made "
     "of overlapping strips, chest plate shaped like a snarling horned demon face, plated skirt over the thighs, black shin guards with football "
     "studs under the armoured boots, crimson gauntlets. Open-faced black helmet with two short thick bull horns and a small gold football on the "
     "brow.", FACE + "the red headband tails and the cream scarf flying behind him."),
    ("bio", "เกราะชีวะสมุทร (เรือใบฟ้า)", "hero-2.jpg",
     "A living parasite armour from the deep sea that has taken over his body and fused with his flesh. It looks GROWN, not made: a tight second skin "
     "of dark navy muscle fibres and cords wrapped round every limb, and over it hard, smooth, sky-blue organic shell plates with sharp curved edges, "
     "like the shell of a crab: ribbed plates over the chest, bulging shoulder shells, segmented belly, plated thighs. A curved bony fin grows out of "
     "each forearm and each calf. Clawed hands, armoured feet with two toes. One round teal gem set deep in the middle of the chest, a smaller teal gem "
     "on the forehead (flat colour, no glow). The head is completely swallowed by a menacing living shell helmet shaped like a manta ray, its two wing "
     "tips swept back like horns, narrow slanted teal eyes without pupils, no mouth, three breathing slits on each cheek. Fierce and monstrous, but "
     "clearly the hero. No metal, no belt, no buckle, no screws, no blood.", "Keep from the attached picture: the red headband tails and the cream scarf "
     "flying behind him, and his broad stocky body."),
    ("gold", "ร่างผมทอง (สิงห์บลู)", "hero-3.jpg",
     "Golden-haired power-up form. His hair is the SAME SHORT LENGTH as in picture 1, but every lock now stands straight up in thick, pointed, bright "
     "golden-yellow spikes, as if a strong wind blew from below (short hair standing on end: NOT long, nothing hangs down to his neck or shoulders, no "
     "mane). Golden-yellow eyebrows, fierce bright emerald-green eyes. Noticeably bigger muscles: thick neck, wide shoulders, bulging bare arms. His own "
     "royal-blue football shirt, now tight over his chest with both sleeves torn off at the shoulders, royal-blue shorts, white socks, his own shoes. "
     "No belt, no buckle, no armour, no gloves, no cape.", FACE.replace("angry thick eyebrows, ", "") + "the red headband with the golden hair standing up above it, and the "
     "cream scarf flying behind him."),
    ("rider", "ไรเดอร์สาลิกา (สาลิกาดง)", "hero-4.jpg",
     "Masked magpie motorcycle hero: tight black leather racing suit with wide white vertical stripes on the chest, white padded shoulder and knee "
     "guards shaped like folded wing feathers, long black gloves, black boots with white football studs, a chunky silver belt with a plain round "
     "football-shaped buckle. The head is fully covered by a glossy black helmet shaped like a magpie's head: one big single emerald-green visor "
     "right across the face (NOT two round insect eyes, NO antennae), a short silver beak over the mouth and three white feathers swept back on top.",
     "Keep from the attached picture: the cream scarf, now longer, flying behind him, and his broad stocky body.")]
PART = {"a": "แผ่น 1 ท่าต่อสู้ (ทำแผ่นนี้ก่อน)", "b": "แผ่น 2 ท่าพิเศษ แนบ 2 ภาพ: ภาพนี้ กับแผ่น 1 ที่ได้มา",
        "d": "แผ่น 4 ท่าแปลงร่าง แนบ 2 ภาพ: ภาพนี้ กับแผ่น 1 ที่ได้มา",
        "c": "แผ่น 3 ท่าเดิน แนบ 2 ภาพ: ภาพนี้ กับแผ่น 1 ที่ได้มา"}
team("form", "ร่างแปลงของพระเอก", "แปลงร่างด้วยปุ่ม Y ตามชุดที่ใส่", "#c98a00", [
    (f"{key}-{n}", "ร่างแปลง", f"{th} {PART[n]}", ref, form(look, keep, n)) for ns in ("abc", "d") for key, th, ref, look, keep in FORMS for n in ns])


_KID = ("red headband with two tails, cream scarf flying behind him, black and white vertical striped football shirt, black shorts, black socks, "
        "white shoes")
_REF = "Using the attached sprite sheet of this exact character as reference, "
_PLAIN = ("in exactly the same pixel-art style, size, scale and outfit. Pure white background, no text, no logos, no shadows, no glow or effects. "
          "3 columns x 2 rows, full body, well separated with plenty of white space, character FACING RIGHT.")
team("belt", "ฉากคาดเข็มขัดแปลงร่าง ไรเดอร์สาลิกา", "แนบแผ่นไรเดอร์ 8 ท่าที่ส่งมาแล้ว gen พร้อมกันได้ทั้ง 3 แผ่น", "#1f9d63", [
    ("a", "ท่า", "คาดเข็มขัด 6 ท่า", "hero-4.jpg", _REF + "draw 6 more poses of the same young man BEFORE he transforms, " + _PLAIN +
     """ Feet planted wide apart at the same spot in every pose:
1) reaching behind his back with his right hand, glaring forward
2) holding a chunky silver belt buckle straight out in front of him in one hand, the two loose ends of the belt hanging down
3) pulling the silver belt open wide with both hands at chest height, the strap stretched tight between his fists
4) pressing the buckle against the front of his waist with one hand, the strap swinging round behind him
5) the belt is now locked round his waist over the shorts, one arm swept across his chest, the other fist pulled back at his hip
6) belt on, one arm thrown up diagonally to the right with a flat hand, the other hand slapping the buckle, shouting
Belt (the same in every pose): thick silver segmented belt with a large oval silver buckle, an original design, a small green gem in the middle.
Outfit (keep exactly): """ + _KID + ". No belt in pose 1."),
    ("b", "ท่า", "ค่อยๆ กลายร่าง 6 ขั้น ท่าต้องตรงกันทุกรูป", "hero-4.jpg", _REF + "draw 6 stages of one transformation, " + _PLAIN +
     """
VERY IMPORTANT: all 6 pictures show EXACTLY the same pose, the same outline, the same size and the same position inside the cell, like frames of an animation. Only the clothes change. Pose: feet wide apart, one arm thrown up diagonally to the right with a flat hand, the other fist at the belt.
1) the young man in his normal clothes with the silver belt on
2) black armoured boots and white knee pads have appeared, the rest is still his normal clothes
3) the black suit now covers both legs up to the belt, the shirt, arms and head are still normal
4) the black and white armoured chest and the white feather shoulder pads have appeared, bare arms, his own head
5) black armoured arms and gloves have appeared, his own face, the helmet just closing round the back of his head
6) complete: the black bird helmet with green eyes, white feather crest and silver beak, exactly like the attached rider
Normal clothes: """ + _KID + ". The cream scarf stays the same in all 6 pictures."),
    ("c", "ภาพซูม", "เข็มขัดล็อก และหมวกปิดหน้า", "hero-4.jpg", """Using the attached sprite sheet as reference for the character and pixel-art style, draw one picture split into two wide panels, one above the other, the same size, separated by a thick pure white line. Detailed pixel art, strong rim light from the right, plain pure black background in both panels, no text, no logos, no glow effects.
TOP PANEL: cinematic close-up of the waist of the young man before he transforms, black and white striped shirt and black shorts, his hand slamming a large oval silver buckle with a green gem onto the front of a thick silver segmented belt, the metal clasps just snapping shut.
BOTTOM PANEL: cinematic close-up of the head and shoulders of the same character facing right, the black bird helmet with a white feather crest is closing over his face in separate metal plates, one fierce eye still visible through the gap, the green eye lens on the other side already in place, cream scarf round his neck.""")])

# the same three scene sheets for the other looks: (key, thai, reference, shirt line, item, poses 2 to 5, stages 2 to 6, close-ups)
SCENES = [
    ("oni", "เกราะอสูรเพลิง", "hero-1.jpg", "his normal football shirt, shorts, socks and shoes exactly as in picture 1, red headband with two tails, "
     "cream scarf flying behind him",
     "a thick black braided rope belt with a large crimson lacquered demon-face plate at the front, two short horns, an original design, a small amber gem in its forehead",
     ["holding the crimson demon-face plate straight out in front of him in one hand, the two loose ends of the black rope hanging down",
      "pulling the black rope tight with both hands at chest height, the demon plate in the middle",
      "pressing the demon plate against the front of his waist with one hand, the rope swinging round behind him",
      "the rope belt is now tied round his waist, one arm swept across his chest, the other fist pulled back at his hip"],
     ["the black shin guards and armoured boots have appeared", "the plated crimson skirt over the thighs has appeared, his shirt, arms and head are still normal",
      "the crimson chest plate with the horned demon face and the wide shoulder guards have appeared, bare arms, his own head",
      "the crimson gauntlets have appeared, the black helmet just closing round the back of his head",
      "complete: the open-faced black helmet with two short bull horns, exactly like picture 2"],
     "his hand slamming the crimson demon-face plate with an amber gem onto the front of the thick black rope belt, the knot pulling tight",
     "the open-faced black horned helmet is closing round his head in separate metal plates, his furious eyes and thick eyebrows in full view"),
    ("bio", "เกราะชีวะสมุทร", "hero-2.jpg", "his normal football shirt, shorts, socks and shoes exactly as in picture 1, red headband with two tails, "
     "cream scarf flying behind him",
"", [], [], "", "")]


# the golden form has no item to put on: he powers up, first clean, then the same poses with the energy painted in
POWER = (
    "1) normal clothes, short dark hair: standing in a fighting stance, both fists up, glaring to the right\n"
    "2) normal clothes, short dark hair: feet planted wide apart, knees bent, both fists clenched hard at his hips, head down, teeth gritted, body shaking with effort\n"
    "3) same crouch, lower: head thrown back, screaming at the sky, veins on his arms, his short dark hair starting to lift\n"
    "4) same crouch, screaming: muscles swelling, sleeves tearing, his hair half dark and half golden and rising, one eye already green\n"
    "5) the burst: his back arched, chest out, both arms thrown down and out to the sides with clenched fists, mouth wide open, sleeves gone, ALL his hair golden and standing straight up\n"
    "6) floating just above the ground, body straight, toes pointing down, arms a little away from his sides, eyes closed, calm, golden hair standing up\n"
    "7) landed: feet wide apart, one fist pulled back at his hip, the other arm stretched out to the right with a clenched fist, fierce green eyes\n"
    "8) standing tall and proud, both fists clenched beside his hips, chin slightly down, staring to the right with a confident smile, golden hair standing up")


def power(fx):
    back = (" Pure white background, no text, no logos, no shadows on the ground, and NO glow, flames, lightning or aura."
            if not fx else " Pure white background, no text, no logos, no shadows on the ground.")
    return ("Pixel-art sprite sheet for a 2D side-scrolling beat 'em up (16-bit arcade style). " + _TWO + "Draw his power-up transformation in 8 poses, "
            "in exactly the same pixel-art style, size, scale and outfit as the attached pictures." + back + " Layout: 4 columns x 2 rows, full body, "
            "exactly the same size and scale in every cell, well separated with plenty of white space, nothing touching the neighbouring pose, character "
            "FACING RIGHT in all poses:\n" + POWER + "\n" +
            ("Paint the energy around him: poses 1 and 2 a few small stones and dust lifting off the ground around his feet; poses 3 and 4 thin golden "
             "lightning crackling over his body and a small flickering golden aura; pose 5 a huge explosive golden aura shooting upwards like a flame, with "
             "lightning; poses 6, 7 and 8 a tall steady golden flame-shaped aura around his whole body. The aura stays inside its own cell and he stays "
             "clearly visible in front of it.\n" if fx else "") +
            "The hair is always SHORT: it only changes colour and stands straight up in thick pointed spikes, it never grows and nothing hangs down to his "
            "neck. No belt, no buckle, no armour, no gloves in any pose.\n"
            "Clothes: poses 1 to 3 exactly as in picture 1; poses 5 to 8 exactly as in picture 2. The red headband with two tails and the cream scarf "
            "flying behind him are in every pose.")


POWER_CLOSE = (
    "Draw one picture split into two wide panels, one above the other, the same size, separated by a thick pure white line. Detailed pixel art, strong "
    "golden rim light from the right, plain pure black background in both panels, no text, no logos, no belt.\n"
    "TOP PANEL: cinematic close-up of his clenched fist and forearm, veins standing out, the muscles swelling, the torn edge of the royal-blue sleeve at "
    "the side, a few thin golden sparks.\n"
    "BOTTOM PANEL: cinematic close-up of his head and shoulders, facing right, screaming. His SHORT hair is standing straight up in thick pointed spikes, "
    "the roots still dark and the tips already bright gold, one eyebrow already golden, one eye already bright green, red headband, cream scarf round his neck.")
_TWO = "Picture 1 shows the young man in his normal clothes. Picture 2 shows the same man transformed. "


def scene(n, normal, item, poses, steps, waist, head):
    if n == "e":
        return (_TWO + "Draw 6 more poses of the young man from picture 1 BEFORE he transforms, " + _PLAIN +
                " Feet planted wide apart at the same spot in every pose:\n1) reaching behind his back with his right hand, glaring forward\n" +
                "".join(f"{i}) {t}\n" for i, t in enumerate(poses, 2)) +
                "6) wearing it round his waist, one arm thrown up diagonally to the right with a flat hand, the other hand slapping it, shouting\n"
                f"The item (the same in every pose): {item}.\nOutfit (keep exactly): {normal}. No item in pose 1.")
    if n == "f":
        return (_TWO + "Draw 6 stages of his transformation, " + _PLAIN +
                "\nVERY IMPORTANT: all 6 pictures show EXACTLY the same pose, the same outline, the same size and the same position inside the cell, "
                "like frames of an animation. Only the clothes change. Pose: feet wide apart, one arm thrown up diagonally to the right with a flat "
                f"hand, the other fist at the waist.\n1) the young man in his normal clothes, wearing round his waist {item}\n" +
                "".join(f"{i}) {t}\n" for i, t in enumerate(steps, 2)) +
                f"Every stage keeps what the earlier stages added.\nNormal clothes: {normal}. The cream scarf stays the same in all 6 pictures.")
    return (_TWO + "Draw one picture split into two wide panels, one above the other, the same size, separated by a thick pure white line. Detailed "
            "pixel art, strong rim light from the right, plain pure black background in both panels, no text, no logos, no glow effects.\n"
            f"TOP PANEL: cinematic close-up of the waist of the young man in his normal clothes from picture 1, {waist}.\n"
            f"BOTTOM PANEL: cinematic close-up of his head and shoulders, facing right, {head}, cream scarf round his neck.")


# the living armour is not put on: it hunts him, swallows him, and hatches as part of him
BEAST = ("The creature: a living parasite from the deep sea, about as big as his torso. A flat, smooth, sky-blue shell shaped like a manta ray with one "
         "round teal gem in the middle, and underneath a bundle of many long, thin, dark navy muscle tendrils. No eyes, no mouth, no blood. An original design.")
TAKEN = _TWO + ("Draw the living armour taking over his body in 8 poses, in exactly the same pixel-art style, size and scale as the attached pictures. Pure "
    "white background, no text, no logos, no shadows, and NO glow, lightning or water effects. No blood, no wounds. Layout: 4 columns x 2 rows, full body, "
    "exactly the same size and scale in every cell, well separated with plenty of white space, nothing touching the neighbouring pose, character FACING "
    "RIGHT in all poses:\n"
    "1) normal clothes: fighting stance, one arm stretched out to the right, palm open, calling the creature (the creature is NOT drawn)\n"
    "2) the creature has slammed onto his back, its shell behind his shoulders, tendrils whipping round his chest and arms, he staggers, eyes wide\n"
    "3) down on one knee, struggling: tendrils tightly round his chest, waist, arms and one leg, sinking into the shirt, he is screaming at the sky\n"
    "4) on both feet, hunched over: navy muscle fibres now cover his legs, body and arms like a second skin, only his head is still free, teeth gritted\n"
    "5) completely swallowed: a smooth figure of navy muscle fibres from head to foot, no face, arms hanging, head down, motionless\n"
    "6) the hatching: back arched, arms and legs flung out, sky-blue shell plates bursting up out of the fibres on his chest, shoulders and limbs, the "
    "plates standing open like petals, the face still smooth\n"
    "7) the plates have snapped shut, the manta-ray helmet is complete, body crouched low like a beast, claws spread, fins on the forearms fully out, head "
    "thrown forward\n"
    "8) fully transformed, exactly like picture 2: standing upright and calm, clenched fists beside his hips, chin slightly down, staring to the right\n"
    + BEAST + "\nClothes: poses 1 to 3 exactly as in picture 1. The red headband tails and the cream scarf flying behind him are in every pose.")
BEASTS = _TWO + ("Draw ONLY the creature from which his armour grows, without the man, 6 pictures in exactly the same pixel-art style and colours as the "
    "armour in picture 2. Pure white background, no text, no logos, no shadows, no glow. 3 columns x 2 rows, exactly the same size and scale in every "
    "cell, well separated with plenty of white space.\n" + BEAST + "\n"
    "1) asleep: rolled up into a closed round shell like a clam, the teal gem just visible through a narrow gap\n"
    "2) waking up: the shell half unfolded, a few tendrils creeping out\n"
    "3) flying to the right like a manta ray, wings spread, all tendrils trailing behind it to the left\n"
    "4) attacking, seen from below: wings spread wide, all tendrils shooting out towards the viewer in every direction\n"
    "5) only the tendrils: a bundle of eight long navy tendrils shooting straight to the right from the left edge of the cell, their tips curling\n"
    "6) only loose shell plates of the armour, separate and not touching: chest plate, two shoulder shells, two forearm plates with fins, two shin plates "
    "with fins, helmet")
TAKEN_CLOSE = _TWO + ("Draw one picture split into two wide panels, one above the other, the same size, separated by a thick pure white line. Detailed pixel "
    "art, strong teal rim light from the right, plain pure black background in both panels, no text, no logos, no blood, no wounds.\n"
    "TOP PANEL: cinematic close-up of his bare forearm and clenched fist, dark navy muscle tendrils winding tightly round it from the left and melting into "
    "a second skin, the first sky-blue shell plate growing out of it.\n"
    "BOTTOM PANEL: cinematic close-up of his head and shoulders, facing right, screaming: navy muscle fibres creep over his face from behind, the sky-blue "
    "manta-ray helmet is closing over them in smooth shell plates, one half of his face is still human with one fierce eye wide open, on the other half the "
    "narrow teal eye is already in place, red headband, cream scarf round his neck.")

team("scene", "ฉากแปลงร่าง อีกร่างที่เหลือ", "ทำหลังได้แผ่น 1 ของร่างนั้นแล้ว แนบ 2 ภาพ: ภาพนี้ กับแผ่น 1 แล้ว gen พร้อมกันได้ทั้ง 3 แผ่น", "#1f9d63", [
    (f"{key}-{n}", "ฉากแปลงร่าง", f"{th} {what}", ref, scene(n, *rest)) for key, th, ref, *rest in SCENES if key != "bio"
    for n, what in (("e", "แผ่น 5 สวมของแปลงร่าง 6 ท่า"), ("f", "แผ่น 6 ค่อยๆ กลายร่าง 6 ขั้น"), ("g", "แผ่น 7 ภาพซูม"))] + [
    ("bio-e", "ฉากแปลงร่าง", "เกราะชีวะสมุทร แผ่น 5 โดนเกราะสิงร่าง 8 ท่า", "hero-2.jpg", TAKEN),
    ("bio-f", "ฉากแปลงร่าง", "เกราะชีวะสมุทร แผ่น 6 ตัวปรสิต กับชิ้นเกราะ (ไม่มีคน)", "hero-2.jpg", BEASTS),
    ("bio-g", "ฉากแปลงร่าง", "เกราะชีวะสมุทร แผ่น 7 ภาพซูม แขนโดนรัด กับ หน้าโดนกลืน", "hero-2.jpg", TAKEN_CLOSE),
    ("gold-e", "ฉากแปลงร่าง", "ร่างผมทอง แผ่น 5 เบ่งพลัง 8 ท่า ไม่มีเอฟเฟค", "hero-3.jpg", power(False)),
    ("gold-f", "ฉากแปลงร่าง", "ร่างผมทอง แผ่น 6 เบ่งพลัง 8 ท่าเดิม มีออร่าทอง", "hero-3.jpg", power(True)),
    ("gold-g", "ฉากแปลงร่าง", "ร่างผมทอง แผ่น 7 ภาพซูม กำหมัด กับ ผมกำลังตั้ง", "hero-3.jpg", _TWO + POWER_CLOSE)])

team("down", "ท่าล้มของร่างแปลง อีกร่างที่เหลือ", "ทำหลังได้แผ่น 1 ของร่างนั้นแล้ว แนบแผ่น 1 นั้น (ภาพที่ให้ไว้คือชุดธรรมดา)", "#4a6fb5", [
    (key, "ท่าล้ม", f"{th} แผ่น 8 โดนตี ล้ม นอน ลุก", ref, _REF + "draw 6 more poses of him, always in the full transformed look, " + _PLAIN + """
1) hit hard in the face, head snapped back, leaning backwards, one foot off the ground
2) knocked off his feet, falling backwards through the air, one arm reaching out
3) about to hit the ground on his back, both legs in the air
4) lying flat on his back on the ground, knocked out, HEAD ON THE LEFT, feet on the right, arms on the ground
5) getting up: down on one knee, one hand on the ground, looking to the right
6) dazed: standing hunched over with his legs apart, one hand on his knee, head hanging""") for key, th, ref, *_ in SCENES + [("gold", "ร่างผมทอง", "hero-3.jpg")]])

# the three super moves of the other looks, six poses each; the fire, the beam and the light are made in the game
FORM_SUPER = {
    "oni": ("ไม้ตาย ดาบเพลิงฟันจอขาด", """1) standing with feet apart, left hand holding a sheathed curved sword at his hip, right hand just gripping the handle, head lowered
2) deep low stance, body coiled, the blade drawn a hand's width out of the sheath
3) dashing far forward to the right, body almost horizontal, sword arm still across his body
4) one huge horizontal slash to the right, arm and blade fully extended, body twisted
5) after the cut: on one knee, back straight, the blade held out low behind him
6) standing calmly, sliding the sword back into the sheath, eyes closed
The sword (the same in every pose): long curved single-edged blade, black handle with dull gold cord, plain round guard, an original design."""),
    "bio": ("ไม้ตาย ลำแสงคลื่นทะเลจากอก", """1) standing with feet apart, both arms crossed over his chest, head lowered
2) arms pulled wide open to both sides, chest pushed forward, the chest plate starting to open like a shell
3) the chest plate fully open in two halves, navy muscle fibres inside and the large round teal gem in the middle, fists clenched at his sides, knees bent
4) firing: leaning forward against the recoil, chest thrust to the right, arms thrown back, feet dug in, head raised
5) pushed backwards by the force, sliding on his feet, chest plate still open
6) standing with one fist raised to his chest, the chest plate closed again"""),
    "gold": ("ไม้ตาย ทุ่มลูกบอลแสงยักษ์", """1) standing with feet wide apart, both hands cupped together at his hip as if holding a small ball
2) both hands rising in front of his chest, palms facing each other with an empty space between them, roaring
3) both arms stretched straight up over his head, palms up, carrying something huge and heavy that is NOT drawn, knees bent
4) jumping high, body arched backwards like a bow, both arms far back behind his head
5) throwing it down to the right with both arms, body bent forward, golden hair standing up
6) landed on both feet, one arm stretched out to the right, chest out, proud""")}
team("super", "ไม้ตายของร่างแปลง อีกร่างที่เหลือ", "ทำหลังได้แผ่น 1 ของร่างนั้นแล้ว แนบแผ่น 1 นั้น (ภาพที่ให้ไว้คือชุดธรรมดา)", "#d8432f", [
    (key, "ไม้ตาย", f"{th} แผ่น 9 {FORM_SUPER[key][0]}", ref, _REF + "draw 6 more poses of his special move, always wearing the full transformed look, " +
     _PLAIN + "\n" + FORM_SUPER[key][1] + "\nDo not draw any flames, beams, balls of light or energy: they are added in the game.")
    for key, th, ref, *_ in SCENES + [("gold", "ร่างผมทอง", "hero-3.jpg")]])

# strange things lying in the street: what he does with each is code, only the thing itself is drawn
_THING = ("in the same detailed 16-bit pixel-art style and line thickness as the attached picture (use it ONLY for the style). Pure white background, no text, "
          "no letters, no numbers, no logos, no brand marks, no shadows, no glow or effects, no people, no hands. Everything seen from the side, well separated "
          "with plenty of white space, nothing touching its neighbour, ")
team("items", "ของแปลกที่เก็บมาใช้ได้", "แนบภาพของเดิมในเกมที่ให้ไว้ เป็นตัวอย่างสไตล์", "#7a4bc9", [
    ("things", "ของแปลก", "ของแปลก แผ่น 1 ของ 12 ชิ้น", "props.jpg", "Pixel-art object sheet for a 2D side-scrolling beat 'em up, " + _THING + """each object about the same size in its cell. Layout: 4 columns x 3 rows, 12 objects:
Row 1: 1) a plain blank red card, slightly tilted, standing upright  2) a shiny golden referee whistle on a short black cord  3) one worn blue-and-white rubber flip-flop sandal  4) a big spiky green durian fruit with its stalk
Row 2: 5) a black iron pot on short legs, overflowing with thick sticky golden-brown toffee  6) a red-and-white electric guitar lying diagonally, neck up to the right  7) a jagged lump of black coal with glowing orange cracks  8) a round black cartoon bomb with a short rope fuse
Row 3: 9) a heavy dark iron cannonball  10) a big round snowball with a few chunks of ice in it  11) a bulging brown cloth sack tied at the top, gold coins spilling out  12) a dark red iron trident, lying diagonally, points up to the right"""),
    ("animals", "ของแปลก", "ของแปลก แผ่น 2 แมวดำ กับ ไก่", "props.jpg", "Pixel-art animation sheet for a 2D side-scrolling beat 'em up, " + _THING + """both animals FACING RIGHT in every pose and exactly the same size from pose to pose. Layout: 4 columns x 3 rows, 12 poses:
Row 1, a scruffy angry black cat with yellow eyes, running cycle: 1) all four legs stretched far out  2) front paws landing  3) all four legs gathered under the body  4) pushing off with the back legs
Row 2, an angry white rooster with a red comb and golden tail feathers, running cycle on its two legs: 5) right leg forward  6) legs passing each other, body up  7) left leg forward, clearly the opposite of pose 5  8) legs passing each other, body up, wings half open
Row 3: 9) the cat leaping with its claws out, hissing  10) the cat sitting calmly, tail round its feet  11) the rooster pecking forward, neck stretched to the right, wings spread  12) the rooster standing proudly, chest out""")])

# four more minions for the Liverpool stage, each of whom forces a different way of fighting
_LFC = " Plain bright-red football shirt with a white collar, plain red shorts, plain red socks."
_BALL = " Never draw a football: the game adds it."
team("lfc", "ลิเวอร์พูล ลูกน้องเพิ่ม 4 คน", "ตัวล้อเลียน แต่ละคนมีท่าประจำตัว", "#a3121f", [
    ("isaeb", "ลูกน้อง", "ลูกน้อง อเล็กซานเดอร์ อิแสบ", MAN, special("A smug, moody goal poacher who has just walked out on his old club: extremely tall and thin like a lamp post, tiny head on a long neck, very long legs, sleepy half-closed eyes, a crooked pointed chin, short dark hair with one bleached lightning-shaped streak, a small packed travel bag with a black-and-white striped cloth sticking out of it slung over his back." + _LFC + " White boots and one black-and-white striped wristband he forgot to take off." + _BALL,
        "low sprinter's crouch, one hand on the ground, eyes fixed on a target far to the left, ready to dash", "very fast long-legged dash to the left, body leaning far forward, long stride", "quick snap shot to the left, kicking leg fully extended, arms out for balance", "cheeky celebration: one finger on his lips telling everybody to be quiet, other hand on his hip, one eyebrow raised")),
    ("wianhua", "ลูกน้อง", "ลูกน้อง ฟลอเรียน เวียนหัว", MAN, special("A tricky little dribbler who spins so much that he makes himself dizzy: short and light, big round head, big round eyes, button nose, pink cheeks, wavy honey-brown hair standing up in a swirl like whipped cream, a silly proud smile." + _LFC + " Bright yellow boots, and a long red scarf that whirls around him." + _BALL,
        "spinning like a ballet dancer on the toes of one foot, arms wrapped close, body turned with his back to the viewer, scarf whirling round him", "coming out of the spin low to the ground with a sweeping heel kick to the left, one leg fully extended", "completely dizzy: knees bent inwards, arms hanging out for balance, head tilted, crossed eyes, tongue out", "both hands on his mouth, cheeks puffed out, about to be sick, bent forward")),
    ("sadbos", "ลูกน้อง", "ลูกน้อง โดมินิก ซัดบอสไหล", MAN, special("A midfielder with a comically powerful right leg: medium height, stiff heroic posture, long rectangular face with a big square jaw, thick dark eyebrows joined in the middle, slicked-up black hair like a brush, and a right thigh and calf twice as thick as the left one, wrapped in white bandages." + _LFC + " A normal black boot on the left foot and one oversized heavy steel-capped red boot on the right foot." + _BALL,
        "winding up a huge shot: big right leg swung as far back as it can go, body arched, left arm pointing to the left at his target, teeth gritted", "thunderous shot to the left: big right leg fully extended at chest height, body leaning back, both arms thrown out", "hopping on one foot, holding his big right boot with both hands, face twisted in pain", "standing with his big right boot resting on an invisible ball (do not draw the ball), arms crossed, chin up")),
    ("storyteller", "ลูกน้อง", "ลูกน้อง น้าเล่าตำนาน", MAN, special("An old-school football magazine writer who never stops telling stories about the good old days: about sixty, short and round, tan skin, long droopy face, very big ears, bulbous nose, bushy white eyebrows, a thick white walrus moustache, an oversized plain beige checked flat cap pulled low, tiny round wire glasses on the tip of his nose, a plain black shirt with a small stand-up collar buttoned to the top, a long plain red scarf, grey trousers, brown leather shoes. He holds a rolled-up old magazine in his right hand in every upright pose, its cover only plain blocks of colour.",
        "telling an endless story: eyes closed, one finger raised, other arm spread wide, mouth open, enjoying himself", "whacking to the left with the rolled-up magazine, arm fully extended, body twisted", "throwing an open magazine to the left like a flying disc, arm fully extended, hand open and empty, an armful of old magazines under the other arm", "glasses off, wiping them on his scarf, eyes squeezed into thin lines, unable to see anything"))])

# the red-and-white shirt: a lunch-delivery ninja cat, shot out of a cannon into his armour
_C6 = "hero-6.jpg"
CAT = ("Lunch-delivery ninja cat armour, comic but heroic: a snow-white and bright-red lacquered armour whose parts are all made of round enamelled tiffin "
       "lunch boxes. Shoulder guards are stacks of three round tiffin tins with silver clasps, the chest plate is one big round red tiffin lid with a plain "
       "white paw print, forearm guards are white tins with red rims, white shin guards with red knee caps shaped like small lids, black ninja cloth under "
       "the armour. Big white cat-paw gauntlets with three short silver claws. An open-faced white helmet with two pointed red-lined cat ears and a small "
       "red forehead plate, his own face in full view with three black whisker marks painted on each cheek. A thick black-and-white ringed cat tail sticking "
       "up behind him, a golden round bell on a red cord at his neck. No robot parts, no sword.")
CAT_KEEP = "Keep from the attached picture: his face, angry thick eyebrows, the red headband tails and the cream scarf flying behind him."
_KID6 = ("red headband with two tails, cream scarf flying behind him, plain red football shirt with pure white sleeves, white shorts, red socks, white shoes")
CANNON = ("The cannon (the same in every picture): a huge, short, fat, bright-red lacquered cannon with thick white rings, its barrel looks like a giant stack "
          "of round tiffin lunch boxes with silver clasps, the muzzle is a round white cat face with two pointed ears and a wide-open mouth as the opening, "
          "on a sturdy wooden cart with two big wheels, a short rope fuse at the back. An original design.")


def cat_form(n):
    t = form(CAT, CAT_KEEP, n)
    return t.replace("feet wide apart, one arm thrown up diagonally to the right with a flat hand, the other fist at his belt, shouting",
                     "feet wide apart, holding up a small golden bell on a red cord, ringing it, shouting")


team("cat", "ชุดแดงขาว ร่างเหมียวนินจา", "ทำแผ่น 1 ก่อน แล้วแผ่นอื่นแนบ 2 ภาพ: ภาพนี้ กับแผ่น 1 ที่ได้มา จากนั้น gen พร้อมกันได้หมด", "#e0302a", [
    ("form-a", "ร่างแปลง", "เหมียวนินจา แผ่น 1 ท่าต่อสู้ (ทำแผ่นนี้ก่อน)", _C6, cat_form("a")),
    ("form-b", "ร่างแปลง", "เหมียวนินจา แผ่น 2 ท่าพิเศษ แนบ 2 ภาพ: ภาพนี้ กับแผ่น 1", _C6, cat_form("b")),
    ("form-d", "ร่างแปลง", "เหมียวนินจา แผ่น 3 แปลงร่างและท่าวิ่ง แนบ 2 ภาพ: ภาพนี้ กับแผ่น 1", _C6, cat_form("d")),
    ("down", "ท่าล้ม", "เหมียวนินจา แผ่น 4 โดนตี ล้ม นอน ลุก แนบแผ่น 1", _C6, _REF + "draw 6 more poses of him, always in the full transformed look, " + _PLAIN + """
1) hit hard in the face, head snapped back, leaning backwards, one foot off the ground
2) knocked off his feet, falling backwards through the air, limbs spread like a startled cat
3) twisting round in mid-air like a cat, belly towards the ground, arms and legs reaching down
4) landed on all fours, back arched, tail straight up, glaring to the right
5) lying flat on his back on the ground, knocked out, HEAD ON THE LEFT, feet on the right, tongue out
6) getting up: down on one knee, one paw on the ground, looking to the right"""),
    ("super", "ไม้ตาย", "เหมียวนินจา แผ่น 5 ไม้ตาย แยกร่างเป็นสามเหมียว แนบแผ่น 1", _C6, _REF + "draw 6 more poses of his special move, always wearing the full transformed look, " +
     _PLAIN + """
1) ninja hand sign: standing with feet together, both paws pressed together in front of his chest, eyes closed
2) crouched very low like a cat ready to pounce, both paws on the ground, tail up, grinning
3) dashing far forward to the right, body almost horizontal, both arms trailing behind him
4) huge horizontal claw slash to the right, arm fully extended, claws spread, body twisted
5) rising claw uppercut, leaping off the ground, one arm stretched straight up, claws spread
6) victory: standing on one leg, one paw raised beside his ear like a lucky cat, winking
Draw only ONE man in each cell: the game makes the copies. Do not draw any speed lines or claw marks: they are added in the game."""),
    ("scene-e", "ฉากแปลงร่าง", "เหมียวนินจา แผ่น 6 โดนยิงขึ้นฟ้า 8 ท่า แนบ 2 ภาพ: ภาพนี้ กับแผ่น 1", _C6, _TWO +
     "Draw how he is shot out of a cannon and puts his armour on in the air, in 8 poses, in exactly the same pixel-art style, size and scale as the attached "
     "pictures. The cannon is NOT drawn. Pure white background, no text, no logos, no shadows, NO smoke, fire, speed lines or glow. Layout: 4 columns x 2 rows, "
     "full body, exactly the same size and scale in every cell, well separated with plenty of white space, nothing touching the neighbouring pose:\n"
     "1) normal clothes: facing right, holding up a small golden bell on a red cord, ringing it, shouting\n"
     "2) normal clothes: jumping up feet first, knees pulled to his chest, one hand holding his headband, as if hopping into a barrel\n"
     "3) normal clothes: only his head, shoulders and both hands, seen from the front, peeking out over an invisible rim, nervous sweat, wide eyes\n"
     "4) normal clothes: flying straight up like a rocket, body stretched vertical, arms pressed to his sides, cheeks and lips blown down by the wind, scarf hanging "
     "straight down\n"
     "5) spinning in the air rolled up like a ball, the black ninja cloth and the white shin guards already on, the rest still normal\n"
     "6) in the air with arms and legs flung out, chest plate, tiffin shoulder guards and paw gauntlets on, bare head\n"
     "7) diving head first down to the right, complete armour with the cat-ear helmet, both claws stretched forward, tail streaming behind\n"
     "8) landed on three points, exactly like picture 2: one knee and one paw on the ground, the other arm swept back, looking up to the right with a fierce grin\n"
     f"Normal clothes: {_KID6}."),
    ("scene-f", "ฉากแปลงร่าง", "เหมียวนินจา แผ่น 7 ปืนใหญ่หน้าแมว กับชิ้นเกราะ (ไม่มีคน) แนบ 2 ภาพ: ภาพนี้ กับแผ่น 1", _C6, _TWO +
     "Draw ONLY objects, without the man, 6 pictures in exactly the same pixel-art style and colours as the armour in picture 2. Pure white background, no text, no "
     "logos, no shadows, no smoke, no fire. 3 columns x 2 rows, well separated with plenty of white space. " + CANNON + "\n"
     "1) the cannon seen from the side, barrel level, pointing right, its cat mouth closed, sleepy eyes\n"
     "2) the same cannon, exactly the same size and position, barrel raised steeply up to the right, mouth wide open, eyes open\n"
     "3) the same cannon, exactly the same size and position, just fired: barrel squashed short and kicked back, cheeks puffed out, eyes shut tight, wheels rolled back\n"
     "4) a small golden round bell on a red cord\n"
     "5) a closed red-and-white tiffin carrier of four stacked round tins with a handle\n"
     "6) the loose parts of the armour, separate and not touching: helmet with cat ears, chest plate, two tiffin shoulder guards, two paw gauntlets, two shin guards, tail"),
    ("scene-g", "ฉากแปลงร่าง", "เหมียวนินจา แผ่น 8 ภาพซูม แนบ 2 ภาพ: ภาพนี้ กับแผ่น 1", _C6, _TWO +
     "Draw one picture split into two wide panels, one above the other, the same size, separated by a thick pure white line. Detailed pixel art, strong rim light from "
     "the right, plain pure black background in both panels, no text, no logos, no glow effects.\n"
     "TOP PANEL: comic close-up of his face in normal clothes, squeezed into the round white-rimmed mouth of the cannon, sweating, eyes looking sideways at a burning "
     "rope fuse at the edge of the picture.\n"
     "BOTTOM PANEL: cinematic close-up of his head and shoulders, facing right, the white cat-ear helmet just snapping shut round his head in separate plates, whisker "
     "marks on his cheeks, one eye flashing, fierce grin with one small fang, golden bell at his neck, cream scarf flying."),
    ("title", "ภาพหน้าแรก", "ชุดแดงขาว ภาพหน้าแรกของเกม", _C6, """Portrait poster illustration, 3:4 aspect ratio, for the title screen of a 2D beat 'em up game. The attached picture shows the game's pixel-art hero: keep his face, hair, proportions and outfit exactly.

Draw him: a tough, cool young football fan street fighter with short spiky messy black hair, thick sharp black eyebrows, a strong jaw, a red headband with two long tails flying behind him and a cream-white scarf with both ends flying behind him. Outfit (keep exactly): plain red football shirt with short pure white sleeves, white shorts, red socks, white boots. Plain clothes: no number, no badge, no sponsor.

Pose: crouched low on a brick wall like a cat about to pounce, one hand on the wall, the other hand raised with the fingers bent like claws, fierce grin, staring straight at the viewer. Full body visible from head to boots, large in the picture, centred, with a little space above his hair and below his boots.

Background and power: a dark old London brick alley at night with an old iron cannon in the shadows, a giant shadowy black cat with glowing yellow eyes looms behind him with its back arched, three huge glowing red claw marks torn across the sky, a full moon. The background gets very dark, almost black, toward all four edges, so the picture can blend into a dark menu.

Art style: bold arcade fighting-game key art that clearly belongs to the same game as the pixel sprites: the same face, the same chunky heroic proportions with a big head (about a quarter of his height), big fists and thick arms, very thick clean black outlines, hard-edged two-tone cel shading, bright saturated colours, crisp high detail. NOT painterly, NOT realistic, NOT soft anime shading.

No text, no letters, no numbers, no logos, no crests, no watermark, no border, no other people in front."""),
    ("cutin", "ภาพตอนปล่อยไม้ตาย", "ชุดแดงขาว ภาพตอนปล่อยไม้ตาย", _C6, """Landscape illustration, 6:5 aspect ratio, art for the super-move cut-in of a 2D beat 'em up game. The attached picture shows the game's pixel-art hero: keep his face, hair, proportions and outfit exactly.

A dramatic close-up from the waist up of a tough, cool young football fan street fighter with short spiky messy black hair, thick sharp black eyebrows, a strong jaw, a red headband with two long tails flying behind him, a cream-white scarf with both ends flying behind him and a plain red football shirt with short pure white sleeves, facing LEFT and turned slightly toward the viewer, filling the picture, his whole head and both hands inside the picture. He grins fiercely with one small fang showing, one hand raised with the fingers bent like claws, the other fist pulled back. Behind him three huge glowing red claw marks and the faint shadow of a giant cat's paw. The background is dark, almost black, at its edges.

Art style: bold arcade fighting-game key art that clearly belongs to the same game as the pixel sprites: the same face, the same chunky heroic proportions with a big head, big fists and thick arms, very thick clean black outlines, hard-edged two-tone cel shading, bright saturated colours, crisp high detail. NOT painterly, NOT realistic, NOT soft anime shading.

No text, no letters, no numbers, no logos, no crests, no watermark.""")])

# the all-red shirt: armour that hatches out of an iron box as a bird of fire
_C7 = "hero-7.jpg"
BIRD = ("Fire bird armour, heroic and elegant: polished crimson metal with thick gold edges, every plate shaped like layered broad feathers. Shoulder guards of "
        "three overlapping feather plates that sweep up and back, a chest plate like two folded wings meeting at a round amber gem, forearm guards with a fan of three "
        "short gold feathers at the elbow, a waist guard of hanging red feather plates, crimson shin guards with small gold talons over the shoes, plain black cloth "
        "under the armour. An open-faced gold tiara-like helmet with a crest of three tall red feathers, his own face in full view. Two folded metal wings on his "
        "back, half as long as his arms, and two long thin tail feathers of gold metal hanging behind his legs. No robot parts, no weapon, no cape.")
BIRD_KEEP = "Keep from the attached picture: his face, angry thick eyebrows, the red headband tails and the cream scarf flying behind him."
_KID7 = "red headband with two tails, cream scarf flying behind him, plain red football shirt, red shorts, red socks, white shoes"
IRONBOX = ("The box (the same in every picture): a heavy square iron box about as big as his chest, blackened old iron with worn red paint, gold corner pieces, a simple "
           "raised picture of a sleeping bird on the front, two leather shoulder straps and a thick iron chain with a ring handle hanging from its lid. An original design.")


def bird_form(n):
    t = form(BIRD, BIRD_KEEP, n)
    return t.replace("feet wide apart, one arm thrown up diagonally to the right with a flat hand, the other fist at his belt, shouting",
                     "feet wide apart, one fist raised straight up, the other arm pulled back hard as if he has just torn on a chain, shouting")


team("bird", "ชุดหงแดง ร่างเกราะนกไฟ", "ทำแผ่น 1 ก่อน แล้วแผ่นอื่นแนบ 2 ภาพ: ภาพนี้ กับแผ่น 1 ที่ได้มา จากนั้น gen พร้อมกันได้หมด", "#c8102e", [
    ("form-a", "ร่างแปลง", "เกราะนกไฟ แผ่น 1 ท่าต่อสู้ (ทำแผ่นนี้ก่อน)", _C7, bird_form("a")),
    ("form-b", "ร่างแปลง", "เกราะนกไฟ แผ่น 2 ท่าพิเศษ แนบ 2 ภาพ: ภาพนี้ กับแผ่น 1", _C7, bird_form("b")),
    ("form-d", "ร่างแปลง", "เกราะนกไฟ แผ่น 3 แปลงร่างและท่าวิ่ง แนบ 2 ภาพ: ภาพนี้ กับแผ่น 1", _C7, bird_form("d")),
    ("down", "ท่าล้ม", "เกราะนกไฟ แผ่น 4 โดนตี ล้ม นอน ฟื้น แนบแผ่น 1", _C7, _REF + "draw 6 more poses of him, always in the full transformed look, " + _PLAIN + """
1) hit hard in the face, head snapped back, leaning backwards, one foot off the ground
2) knocked off his feet, falling backwards through the air, arms and legs trailing
3) lying flat on his back on the ground, knocked out, HEAD ON THE LEFT, feet on the right, wings folded under him
4) getting up: down on one knee, one fist on the ground, looking to the right
5) curled up kneeling, arms round his knees, head down, both metal wings closed in front of him like an egg
6) rising out of that egg: standing on his toes, chest out, arms and both metal wings thrown wide open, shouting at the sky"""),
    ("super", "ไม้ตาย", "เกราะนกไฟ แผ่น 5 ไม้ตาย กลายเป็นนกไฟโฉบ แนบแผ่น 1", _C7, _REF + "draw 6 more poses of his special move, always wearing the full transformed look, " +
     _PLAIN + """
1) crouched low, both arms crossed in front of his chest, wings folded tight, eyes closed
2) leaping straight up, one fist raised, wings half open, legs together
3) hovering high in the air, seen from the front, arms and wings spread as wide as possible, legs together
4) diving steeply down to the right, fist first, body stretched straight, wings swept back
5) flying level to the right close to the ground, both arms swept back, wings spread flat, chest forward
6) landed: down on one knee, back arched, one arm swept out behind him, wings slowly folding, calm face
Do not draw any fire or feathers in the air: they are added in the game."""),
    ("scene-e", "ฉากแปลงร่าง", "เกราะนกไฟ แผ่น 6 ดึงโซ่ เปิดกล่อง สวมเกราะ 8 ท่า แนบ 2 ภาพ: ภาพนี้ กับแผ่น 1", _C7, _TWO +
     "Draw how the armour flies onto him, in 8 poses, in exactly the same pixel-art style, size and scale as the attached pictures. Pure white background, no text, "
     "no logos, no shadows, NO fire, sparks, light or glow. Layout: 4 columns x 2 rows, full body, exactly the same size and scale in every cell, well separated with plenty "
     "of white space, nothing touching the neighbouring pose:\n"
     "1) normal clothes: standing facing right, the iron box on his back by its straps, thumbs under the straps, head low, eyes in shadow\n"
     "2) normal clothes, no box: down on one knee, one arm stretched back and down, his fist closed round the ring of a short piece of iron chain\n"
     "3) normal clothes, no box: standing up fast, tearing the chain up over his head with one arm, shouting\n"
     "4) normal clothes: floating just off the ground, seen from the front, arms spread wide, head back, eyes closed, hair and scarf blown upwards\n"
     "5) floating, seen from the front, black cloth and the shin guards on, the rest still normal, looking down at his legs\n"
     "6) floating, seen from the front, shin guards, waist guard and chest plate on, one forearm guard on, that fist clenched before his chest, bare head\n"
     "7) all the armour on but the helmet, wings still folded, both hands lifting the gold helmet onto his head, eyes to the right\n"
     "8) complete armour, landed facing right, feet wide apart, one fist forward, both metal wings snapped wide open behind him, fierce look\n"
     f"Normal clothes: {_KID7}."),
    ("scene-f", "ฉากแปลงร่าง", "เกราะนกไฟ แผ่น 7 กล่องเหล็ก รูปปั้นนก กับชิ้นเกราะ (ไม่มีคน) แนบ 2 ภาพ: ภาพนี้ กับแผ่น 1", _C7, _TWO +
     "Draw ONLY objects, without the man, 6 pictures in exactly the same pixel-art style and colours as the armour in picture 2. Pure white background, no text, no "
     "logos, no shadows, no fire, no glow. 3 columns x 2 rows, well separated with plenty of white space. " + IRONBOX + "\n"
     "1) the box standing closed on the ground, seen from the front\n"
     "2) the same box, exactly the same size and position, its lid thrown open and its four sides folded down like petals, empty inside\n"
     "3) the armour put together as a statue of a proud sitting bird facing right: the shoulder guards and wings are its wings, the helmet its head, the waist guard its tail\n"
     "4) the same metal bird, exactly the same parts, flying to the right with wings spread wide\n"
     "5) a long straight piece of thick iron chain with a ring handle at one end\n"
     "6) the loose parts of the armour, separate and not touching: helmet, chest plate, two shoulder guards, two forearm guards, waist guard, two shin guards, two wings"),
    ("scene-g", "ฉากแปลงร่าง", "เกราะนกไฟ แผ่น 8 ภาพซูม แนบ 2 ภาพ: ภาพนี้ กับแผ่น 1", _C7, _TWO +
     "Draw one picture split into two wide panels, one above the other, the same size, separated by a thick pure white line. Detailed pixel art, strong warm rim light from "
     "the right, plain pure black background in both panels, no text, no logos, no glow effects.\n"
     "TOP PANEL: cinematic close-up of his fist in normal clothes gripping the ring of the iron chain, the chain pulled tight across the whole panel, knuckles white.\n"
     "BOTTOM PANEL: cinematic close-up of his head and shoulders, facing right, the gold helmet with its red feather crest just settled on his head, eyes opening, calm and "
     "fierce, crimson feather shoulder guards, cream scarf flying."),
    ("title", "ภาพหน้าแรก", "ชุดหงแดง ภาพหน้าแรกของเกม", _C7, """Portrait poster illustration, 3:4 aspect ratio, for the title screen of a 2D beat 'em up game. The attached picture shows the game's pixel-art hero: keep his face, hair, proportions and outfit exactly.

Draw him: a tough, cool young football fan street fighter with short spiky messy black hair, thick sharp black eyebrows, a strong jaw, a red headband with two long tails flying behind him and a cream-white scarf with both ends flying behind him. Outfit (keep exactly): plain red football shirt with short red sleeves, red shorts, red socks, white boots, all one red. Plain clothes: no number, no badge, no sponsor.

Pose: standing tall, seen slightly from below, one fist raised high to the sky, the other arm stretched out behind him, shouting, staring straight at the viewer. Full body visible from raised fist to boots, large in the picture, centred, with a little space above his fist and below his boots.

Background and power: a dark river port at night with old warehouses, a gigantic bird made of golden red fire rises behind him with its wings spread to both sides, ashes and sparks drift up. The background gets very dark, almost black, toward all four edges, so the picture can blend into a dark menu.

Art style: bold arcade fighting-game key art that clearly belongs to the same game as the pixel sprites: the same face, the same chunky heroic proportions with a big head (about a quarter of his height), big fists and thick arms, very thick clean black outlines, hard-edged two-tone cel shading, bright saturated colours, crisp high detail. NOT painterly, NOT realistic, NOT soft anime shading.

No text, no letters, no numbers, no logos, no crests, no watermark, no border, no other people in front."""),
    ("cutin", "ภาพตอนปล่อยไม้ตาย", "ชุดหงแดง ภาพตอนปล่อยไม้ตาย", _C7, """Landscape illustration, 6:5 aspect ratio, art for the super-move cut-in of a 2D beat 'em up game. The attached picture shows the game's pixel-art hero: keep his face, hair, proportions and outfit exactly.

A dramatic close-up from the waist up of a tough, cool young football fan street fighter with short spiky messy black hair, thick sharp black eyebrows, a strong jaw, a red headband with two long tails flying behind him, a cream-white scarf with both ends flying behind him and a plain all-red football shirt, facing LEFT and turned slightly toward the viewer, filling the picture, his whole head and both hands inside the picture. He shouts with one fist raised beside his head, the other arm swept out behind him. Behind him the spread burning wings of a golden red fire bird. The background is dark, almost black, at its edges.

Art style: bold arcade fighting-game key art that clearly belongs to the same game as the pixel sprites: the same face, the same chunky heroic proportions with a big head, big fists and thick arms, very thick clean black outlines, hard-edged two-tone cel shading, bright saturated colours, crisp high detail. NOT painterly, NOT realistic, NOT soft anime shading.

No text, no letters, no numbers, no logos, no crests, no watermark.""")])

# ---- the white-sleeved shirt: a flying suit of steel out of the gunners' workshop
_C8 = "hero-8.jpg"
IRON = ("High-tech steel flying suit built in a cannon foundry, sleek, heavy and heroic: smooth close-fitting crimson plates on chest, thighs and helmet, pure white plates on both "
        "arms, dark gunmetal at every joint, small brass rivets. In the middle of the chest an upright amber furnace window with three horizontal bars. A short round "
        "gun muzzle set into the back of each forearm, a small round thruster in each palm and under each boot, two folded short cannon barrels lying flat on his back behind the "
        "shoulders. A closed smooth helmet: white jaw guard, crimson crown with one low steel fin from front to back, one wide ice-blue visor band instead of eyes. No cape, no letters.")
IRON_KEEP = "Keep from the attached picture: his stocky build, and the red headband tails and the cream scarf flying behind him, coming out at the neck of the helmet."
_KID8 = "red headband with two tails, cream scarf flying behind him, plain red football shirt with pure white sleeves, white shorts, red socks, white shoes"


def iron_form(n):
    return form(IRON, IRON_KEEP, n).replace("feet wide apart, one arm thrown up diagonally to the right with a flat hand, the other fist at his belt, shouting",
                                            "feet wide apart, one arm stretched out to the right with the palm open, the other fist at his hip, shouting")


team("iron", "ชุดปืนใหญ่แขนขาว ร่างเกราะเหล็กไฮเทค", "ทำแผ่น 1 ก่อน แล้วแผ่นอื่นแนบ 2 ภาพ: ภาพนี้ กับแผ่น 1 ที่ได้มา จากนั้น gen พร้อมกันได้หมด", "#e0302a", [
    ("form-a", "ร่างแปลง", "เกราะเหล็ก แผ่น 1 ท่าต่อสู้ (ทำแผ่นนี้ก่อน)", _C8, iron_form("a")),
    ("form-b", "ร่างแปลง", "เกราะเหล็ก แผ่น 2 ท่าพิเศษ แนบ 2 ภาพ: ภาพนี้ กับแผ่น 1", _C8, iron_form("b")),
    ("form-d", "ร่างแปลง", "เกราะเหล็ก แผ่น 3 แปลงร่างและท่าวิ่ง แนบ 2 ภาพ: ภาพนี้ กับแผ่น 1", _C8, iron_form("d")),
    ("down", "ท่าล้ม", "เกราะเหล็ก แผ่น 4 โดนตี ล้ม นอน ลุก แนบแผ่น 1", _C8, _REF + "draw 6 more poses of him, always in the full transformed look, " + _PLAIN + """
1) hit hard in the face, head snapped back, leaning backwards, one foot off the ground
2) knocked off his feet, falling backwards through the air, arms and legs trailing
3) lying flat on his back on the ground, knocked out, HEAD ON THE LEFT, feet on the right, visor dark
4) getting up: down on one knee, one fist on the ground, looking to the right
5) hovering just off the ground, body upright, both palms pressed down beside his hips, toes pointing down
6) heavy landing: down on one knee, one fist punched into the ground, the other arm stretched back, head up"""),
    ("super", "ไม้ตาย", "เกราะเหล็ก แผ่น 5 ไม้ตาย กางปืนยิงทั้งตัว แนบแผ่น 1", _C8, _REF + "draw 6 more poses of his special move, always wearing the full transformed look, " +
     _PLAIN + """
1) feet planted wide, both forearms crossed in front of his chest, head low
2) the two cannon barrels on his back swinging up over his shoulders, arms opening
3) braced to fire: both cannon barrels locked forward over his shoulders pointing right, both arms stretched to the right with open palms, knees bent
4) the same firing pose pushed back hard by the recoil, leaning backwards, heels digging in
5) flying level to the right, body stretched straight, both arms back along his sides, palms open
6) standing at ease after the shots, barrels folding down, one arm hanging, the other hand resting on his hip, chin up
Do not draw any beams, fire, smoke or light: they are added in the game."""),
    ("scene-e", "ฉากแปลงร่าง", "เกราะเหล็ก แผ่น 6 สวมเกราะ 8 ท่า แนบ 2 ภาพ: ภาพนี้ กับแผ่น 1", _C8, _TWO +
     "Draw how the suit closes round him piece by piece, in 8 poses, in exactly the same pixel-art style, size and scale as the attached pictures. Pure white background, no text, "
     "no logos, no shadows, no machines, NO fire, sparks, light or glow. Layout: 4 columns x 2 rows, full body, exactly the same size and scale in every cell, well separated with plenty "
     "of white space, nothing touching the neighbouring pose:\n"
     "1) normal clothes: standing facing right, holding a small steel remote with one big red button, thumb about to press it, cheeky grin\n"
     "2) normal clothes: seen from the front, feet on two marks, arms held out to both sides, looking straight ahead\n"
     "3) seen from the front, same arms-out pose, both steel boots and shin plates on, the rest still normal, looking down at them\n"
     "4) seen from the front, same arms-out pose, legs and hips in steel, both white arm plates on, his red shirt still showing, bare head\n"
     "5) seen from the front, same arms-out pose, chest plate with the furnace window closed too, bare head, eyes shut tight as if it pinched him\n"
     "6) the whole suit but the helmet, seen from the front, fists clenched at his sides, calm face, looking straight ahead\n"
     "7) complete suit with the helmet closed, flying straight up, arms along his sides, palms down, toes pointing down\n"
     "8) complete suit, landed facing right, feet wide apart, one arm stretched out to the right with the palm open, the two cannon barrels up over his shoulders\n"
     f"Normal clothes: {_KID8}."),
    ("scene-f", "ฉากแปลงร่าง", "เกราะเหล็ก แผ่น 7 แขนกล ปืนใหญ่ กับชิ้นเกราะ (ไม่มีคน) แนบ 2 ภาพ: ภาพนี้ กับแผ่น 1", _C8, _TWO +
     "Draw ONLY objects, without the man, 6 pictures in exactly the same pixel-art style and colours as the suit in picture 2. Pure white background, no text, no "
     "logos, no shadows, no fire, no glow. 3 columns x 2 rows, well separated with plenty of white space. An original design:\n"
     "1) a workshop robot arm reaching in from the left, orange-painted steel with three joints and an open gripper hand at its right end, base at the bottom left\n"
     "2) exactly the same robot arm holding a power screwdriver instead of the gripper\n"
     "3) a big old black iron cannon on a wooden carriage with two wheels, facing right, seen from the side\n"
     "4) a round steel floor platform with two foot marks and a ring of small lamps, seen from slightly above\n"
     "5) a small steel hand remote with one big red button and a short aerial\n"
     "6) the loose parts of the suit, separate and not touching: closed helmet, chest plate, two white arm plates, two gauntlets, hip plate, two boots with shin plates, two cannon barrels"),
    ("scene-g", "ฉากแปลงร่าง", "เกราะเหล็ก แผ่น 8 ภาพซูม แนบ 2 ภาพ: ภาพนี้ กับแผ่น 1", _C8, _TWO +
     "Draw one picture split into two wide panels, one above the other, the same size, separated by a thick pure white line. Detailed pixel art, strong ice-blue rim light from "
     "the right, plain pure black background in both panels, no text, no logos, no glow effects.\n"
     "TOP PANEL: cinematic close-up of his own bare face from the front inside the open helmet, the crimson crown raised above his forehead, eyes sharp, one eyebrow up, confident half smile.\n"
     "BOTTOM PANEL: cinematic close-up of the same helmet now completely shut, head and shoulders, turned slightly to the right, the wide ice-blue visor band bright, cream scarf flying."),
    ("title", "ภาพหน้าแรก", "ชุดปืนใหญ่แขนขาว ภาพหน้าแรกของเกม", _C8, """Portrait poster illustration, 3:4 aspect ratio, for the title screen of a 2D beat 'em up game. The attached picture shows the game's pixel-art hero: keep his face, hair, proportions and outfit exactly.

Draw him: a tough, cool young football fan street fighter with short spiky messy black hair, thick sharp black eyebrows, a strong jaw, a red headband with two long tails flying behind him and a cream-white scarf with both ends flying behind him. Outfit (keep exactly): plain red football shirt with short pure white sleeves, white shorts, red socks, white boots. Plain clothes: no number, no badge, no sponsor.

Pose: standing with one boot on the barrel of an old iron cannon, one arm pointing straight out at the viewer, the other fist on his hip, cocky grin, staring straight at the viewer. Full body visible from hair to boots, large in the picture, centred, with a little space above his hair and below his boots.

Background and power: a dark steel workshop at night, orange robot arms and hanging tools in the shadows, behind him the giant dark outline of a steel flying suit with one wide ice-blue shining visor, sparks fall from above. The background gets very dark, almost black, toward all four edges, so the picture can blend into a dark menu.

Art style: bold arcade fighting-game key art that clearly belongs to the same game as the pixel sprites: the same face, the same chunky heroic proportions with a big head (about a quarter of his height), big fists and thick arms, very thick clean black outlines, hard-edged two-tone cel shading, bright saturated colours, crisp high detail. NOT painterly, NOT realistic, NOT soft anime shading.

No text, no letters, no numbers, no logos, no crests, no watermark, no border, no other people in front."""),
    ("cutin", "ภาพตอนปล่อยไม้ตาย", "ชุดปืนใหญ่แขนขาว ภาพตอนปล่อยไม้ตาย", _C8, """Landscape illustration, 6:5 aspect ratio, art for the super-move cut-in of a 2D beat 'em up game. The attached picture shows the game's pixel-art hero: keep his face, hair, proportions and outfit exactly.

A dramatic close-up from the waist up of a tough, cool young football fan street fighter with short spiky messy black hair, thick sharp black eyebrows, a strong jaw, a red headband with two long tails flying behind him, a cream-white scarf with both ends flying behind him and a plain red football shirt with short pure white sleeves, facing LEFT and turned slightly toward the viewer, filling the picture, his whole head and both hands inside the picture. He shouts an order with one arm thrown forward, the finger pointing, the other hand raised in a salute at his headband. Behind him three old iron cannons fire at once with big orange muzzle flashes. The background is dark, almost black, at its edges.

Art style: bold arcade fighting-game key art that clearly belongs to the same game as the pixel sprites: the same face, the same chunky heroic proportions with a big head, big fists and thick arms, very thick clean black outlines, hard-edged two-tone cel shading, bright saturated colours, crisp high detail. NOT painterly, NOT realistic, NOT soft anime shading.

No text, no letters, no numbers, no logos, no crests, no watermark.""")])

# ---------------------------------------------------------------- big half-body portraits of the bosses (boss talk + big-move cut-in)
def portrait(look, a, b):
    return ("Character art for a 2D beat 'em up game: two half-body portraits of the same boss, side by side in one wide 16:9 landscape picture. "
            "The attached picture shows this boss as small game sprites. Redraw him LARGE with much more detail: same face, hair, body shape, clothes and colours, "
            "in the same detailed pixel-art style with crisp pixels, a dark outline all around him and strong light and shade.\n\n"
            f"WHO HE IS: {look}\n\n"
            "FACE: he is an original, completely fictional comedy character, NOT based on or resembling any real person, footballer or celebrity. "
            "Draw a funny cartoon caricature with exaggerated features and a big readable expression, not a realistic portrait.\n\n"
            f"LEFT PORTRAIT, before the fight: {a}\n"
            f"RIGHT PORTRAIT, after losing the fight: {b} Slapstick and funny: a small bump or a sticking plaster and messy clothes are fine, no blood and no real wounds.\n\n"
            "LAYOUT: both portraits show him from the waist up, the same size, body and face turned to the LEFT (three-quarter view). "
            "The whole head, hair, headwear, hands and elbows are visible with free space above and at the sides; only the waist is cut off, by the bottom edge of the picture. "
            "Leave a wide empty gap between the two portraits, nothing overlaps or touches.\n\n"
            "BACKGROUND: one flat, solid, bright green colour everywhere (green screen), with no gradient, no floor, no shadow, no scenery, no frame, and no green light on the character.\n\n"
            "Do not draw any text, letters, numbers, logos, club badges, sponsor marks, speech bubbles, glow or effects, and no other people.")


team("portrait", "ภาพบอสครึ่งตัว", "ใช้ตอนบอสคุยและตอนบอสปล่อยท่าไม้ตาย ภาพละ 2 สีหน้า", "#8a2be2", [
    (f"{n}-{k}", "ภาพบอส", th, f"boss-{n}.jpg", portrait(*x)) for n, (k, th, *x) in enumerate([
        ("devil", "บรูโน่ แฟนแน่นเดซ (แมนยู)",
         "the hot-tempered captain of a devil theatre. Short spiky black hair, thick black eyebrows, a full dark beard; for this portrait give him a much bigger pointed nose and a wider cartoon jaw than the small sprite. Plain red football shirt, a plain white captain's armband on his upper arm, white shorts.",
         "shouting and complaining dramatically, mouth wide open, one eyebrow up, both arms spread wide with open palms.",
         "sulking like a child, lower lip pushed out, tears in the corners of his eyes, hair flattened, the armband slipping down to his wrist."),
        ("rock", "เวอร์จิ้น แวนดิ้น (ลิเวอร์พูล)",
         "the towering, very calm giant of a 1960s rock-and-roll town. Short brown hair, full dark beard; for this portrait give him a much longer cartoon face, a huge square chin and small sleepy eyes compared with the small sprite. Broad shoulders, big arms, plain red football shirt with a simple round collar.",
         "completely sure of himself, chin up, half-closed eyes, a small superior smile, both arms raised to call for applause.",
         "dazed and cross-eyed, jaw hanging open, hair sticking up as if electrified, both arms hanging limp."),
        ("cannon", "มิเกล อาเต๊ะท่า (อาร์เซน่อล)",
         "the vain and overthinking commander of a cannon fortress. Perfectly neat side-parted black hair, light stubble; for this portrait give him very thin high eyebrows, a long narrow nose and a pointed chin, more cartoonish than the small sprite. Black sweater over a beige shirt collar, dark trousers.",
         "striking a thinker's pose, eyes closed, a smug little smile, one hand on his chin and the other arm folded under it.",
         "his perfect hair completely ruined, face black with soot, eyes wide in panic, both hands grabbing his own head."),
        ("ice", "น้องหนาว (เชลซี)",
         "the sleepy, always freezing young prince of an ice palace. Short curly light-brown hair with a little frost on it, a boyish face with heavy eyelids, a big round pink cold nose and large ears, more cartoonish than the small sprite. Slim, plain royal-blue football shirt with a blue collar.",
         "hugging himself and shivering, yet looking coolly down his nose with a tiny smirk, a little puff of cold breath at his mouth.",
         "sneezing miserably, eyes squeezed shut, red nose, an icicle hanging from his hair, wrapped tightly in his own arms."),
        ("giant", "แดน ตัวเบิ้ม (นิวคาสเซิล)",
         "a gigantic shipyard foreman from a coal town. Long rectangular face, very long chin, tiny eyes close together, big ears, short blond hair under a flat grey cloth cap, black-and-white vertically striped football shirt with rolled-up sleeves, thick brown leather work gloves, a brown leather tool belt.",
         "looking down for someone tiny, one gloved hand shading his eyes, a crooked mean grin, very wide shoulders.",
         "the cap crushed over one eye, a large bump pushing it up, tongue hanging out, eyes rolling in different directions."),
        ("villain", "จอห์น แม็กก้น (วิลล่า)",
         "the vain villain of a dark mansion. Slicked-back brown hair, thin moustache with curled-up ends, a pointed little goatee, claret football shirt with light-blue sleeves, a claret velvet cape with a high collar.",
         "looking back over his shoulder with one eyebrow raised and a wicked smile, twirling one end of his moustache with two fingers.",
         "furious and humiliated, one side of the moustache pointing up and the other hanging down, cape torn, hair in his face, teeth clenched."),
        ("candy", "เจมส์ ทาร์โคตรโหด (เอฟเวอร์ตัน)",
         "the rough foreman of a candy factory. Completely bald, huge bushy black eyebrows, flat broken nose, square jaw, thick neck, a blue paper factory cap, plain royal-blue football shirt with a white collar, a brown leather apron stained with toffee, brown gloves.",
         "roaring with laughter, mouth wide open, eyes squeezed shut, slapping his own chest with one big hand.",
         "covered in sticky golden toffee, a round lollipop stuck to his forehead, the paper cap squashed, a sad confused frown."),
        ("stone", "แกรนิต หัวหิน (ซันเดอร์แลนด์)",
         "a stubborn man who is partly made of stone. Square head, short flat-top black hair like a brush, tiny frowning eyes, big square nose, grey granite plates with small cracks on his forehead, shoulders, forearms and fists, red-and-white vertically striped football shirt.",
         "arms crossed like a statue, one eyebrow raised, looking completely unimpressed.",
         "big cracks through the stone forehead, small stone crumbs falling off his shoulders, eyes wide with surprise, mouth a small round O."),
        ("rooster", "มิคกี้ ฟาน เดอ วิ่ง (สเปอร์ส)",
         "a super-fast runner who behaves like a proud fighting rooster. Long neck, narrow face, a long pointed beak-like nose, tall spiky bright golden hair shaped like a rooster's crest, very lean, plain white football shirt with a navy collar, navy shorts.",
         "chest pushed far out, chin up, eyes closed, a very smug smile, both fists on his hips with the elbows out like wings.",
         "like a plucked chicken, the golden crest drooping over his face, a few white feathers stuck in his hair, eyes wide and stunned."),
        ("viking", "เออร์ลิ่ง ฮาลั่น (ซิตี้)",
         "the enormous captain of a flying golden viking ship. A golden helmet with small golden wings, a thick orange braided beard, huge shoulders with white fur trim, plain sky-blue football shirt, a wide brown leather belt.",
         "peacefully meditating, eyes closed, a blissful and slightly creepy smile, both hands held up with thumb and finger touching.",
         "the helmet turned sideways over one eye with one wing bent, the beard braids undone, crying loudly with a huge open mouth."),
        ("referee", "มิสเตอร์ปรี๊ด (ห้อง VAR)",
         "the crazy all-powerful referee of a video control room. Bald on top with two wild black tufts of hair at the sides, round glasses, a small black moustache, a silver whistle, a headset with a microphone, black referee shirt with a yellow collar, one plain red card and one plain yellow card tucked into his belt.",
         "blowing the whistle with puffed-out cheeks, eyes huge behind the glasses, pointing to the left with both hands.",
         "the glasses cracked and crooked, the headset cable tangled around his head and ears, the whistle falling from his open mouth, holding up a small plain white flag."),
    ], 1)])


# ---------------------------------------------------------------- the first four bosses drawn again to match their big portraits
def redraw(look, layout, poses):
    return ("Pixel-art sprite sheet for a 2D side-scrolling beat 'em up (detailed 16-bit arcade style, crisp pixels, dark outline). "
            "The attached picture shows one boss: his big portrait on the left and two of his old small sprites on the right. "
            "Draw him as a full-body game sprite with the FACE, hair, clothes and cartoon style of the big portrait, and the height and body build of the small sprites. "
            "Head slightly bigger than real life so that the face is easy to read.\n\n"
            f"Character: {FAKE} {look}\n\n"
            "Pure white background, no text, no labels, no numbers, no logos, no badges, no brand marks, no shadows on the ground, no visual effects, "
            "no ball and no other objects (they are added in the game).\n\n"
            f"Layout: 4 columns x 2 rows, 8 poses, {GRID}\n{poses}\n\n"
            f"{layout}")


SAME = ("His size, face, hair and clothes are exactly the same in all 8 poses. Do not crop any hand or foot.")
BASIC = ("Row 1: 1) {0}  2) walk, left leg forward, right arm forward  3) walk, right leg forward, left arm forward, a calm walking step and NOT a run, "
         "clearly the opposite legs of pose 2  4) {1}\n"
         "Row 2: 5) {2}  6) hurt, recoiling back, mouth open  7) knocked into the air, falling backward, arms flailing  8) lying flat on his back, knocked out")
MORE = ("Row 1: 1) getting up from the ground, one knee and one hand on the ground, angry  2) dizzy, knees bent, arms hanging, eyes rolling, mouth open  "
        "3) rage: {0}  4) blocking: {1}\nRow 2: 5) {2}  6) {3}  7) {4}  8) {5}")
FOUR = [
    ("devil", "บรูโน่ แฟนแน่นเดซ (แมนยู)", 1,
     "The hot-tempered captain: short spiky black hair, thick black eyebrows, big pointed nose, full dark beard, plain red football shirt, a plain white captain's armband on his upper arm, white shorts, black socks, black boots.",
     ("fighting stance, fists up, angry", "strong side-foot kick to the left, leg fully extended", "taunt: shouting to the sky, both arms spread wide with open palms"),
     ("screaming, fists clenched at his sides, body leaning forward", "both forearms crossed in front of his face",
      "winding up a powerful football shot, kicking leg swung far back, arms out for balance", "follow-through of that shot, kicking leg high in front to the left, body leaning back",
      "sliding tackle along the ground to the left, one leg stretched out", "pretending to be badly hurt: sitting on the ground, holding his shin with both hands, crying loudly")),
    ("rock", "เวอร์จิ้น แวนดิ้น (ลิเวอร์พูล)", 2,
     "The towering calm giant: very tall and broad, short brown hair, full dark beard, long face with a square chin, sleepy eyes, plain red football shirt, red shorts, red socks, black boots.",
     ("standing tall like a wall, fists low, completely calm", "heavy straight punch to the left, arm fully extended", "taunt: both arms raised high to call for applause, chin up, eyes half closed"),
     ("roaring, both arms bent with clenched fists, muscles tense", "both arms held out wide like a wall, feet planted",
      "leaping high into the air, both fists together above his head, knees bent", "landing smash, both fists hammered on the ground in front of him on the left, body low",
      "header, whole body thrown forward to the left, forehead leading", "calmly pointing to the left with one straight arm, giving an order")),
    ("cannon", "มิเกล อาเต๊ะท่า (อาร์เซน่อล)", 3,
     "The vain commander: slim, perfectly neat side-parted black hair, thin eyebrows, long narrow nose, light stubble, black sweater over a beige shirt collar, dark trousers, black shoes.",
     ("standing with crossed arms, looking down his nose", "sharp two-handed push to the left, arms fully extended", "taunt: thinker's pose, eyes closed, one hand on his chin, the other hand on his hip"),
     ("hair ruined, both hands grabbing his own head, screaming", "leaning far back, both palms held out in front of him, scared",
      "giving the signal to fire: one arm raised straight up above his head, mouth wide open", "arm swung down and pointing hard to the left, body leaning forward",
      "wild touchline gestures, both arms pointing in different directions, jumping with both feet off the ground", "crouching, both hands covering his ears, eyes squeezed shut, as if something very loud goes off")),
    ("ice", "น้องหนาว (เชลซี)", 4,
     "The sleepy, always freezing young prince: slim and tall, short curly light-brown hair with a little frost, big round pink nose, large ears, heavy eyelids, plain royal-blue football shirt, royal-blue shorts, white socks, black boots.",
     ("standing lazily, arms hanging, bored", "kick to the left, leg fully extended", "taunt: hugging himself and shivering, knees together, tiny smirk"),
     ("suddenly wide awake, eyes wide open, fists clenched, shouting", "curled up small behind his crossed arms, shoulders raised",
      "taking a very deep breath, cheeks and chest puffed out, body leaning back", "blowing hard to the left, lips rounded, body leaning forward, arms swept back",
      "winding up a curling football shot, kicking leg far back, one arm out", "sliding to the left on both feet like on ice, knees bent, arms out, laughing")),
]
team("redraw", "บอส 4 ตัวแรก วาดใหม่ทั้งชุด", "ให้หน้าเข้ากับภาพครึ่งตัว และมีท่าเท่าบอสตัวอื่น คนละ 2 แผ่น", "#d9480f", [
    (f"{k}-{s}", "บอส", f"{th} แผ่น {s.upper()} {'ท่าพื้นฐาน' if s == 'a' else 'ท่าโจมตีและท่าโกรธ'}", f"redraw-{n}.jpg", redraw(look, SAME, (BASIC if s == "a" else MORE).format(*(a if s == "a" else b))))
    for k, th, n, look, a, b in FOUR for s in "ab"])


# ---------------------------------------------------------------- paintings for the story scenes and the chapter cards
def scene(what, keep, box=True, rough=False):
    return ("Wide 16:9 landscape painting for a story scene of a 2D beat 'em up game about football fans. Detailed pixel-art style with rich light and shade, "
            + ("the quality of a hand-painted 2D game background. The attached picture is only a ROUGH LAYOUT SKETCH: take the places and sizes from it, not its flat drawing style. " if rough else
               "the same style as the attached picture. ") + "Playful and a little over the top, like a cartoon and not a photo.\n\n"
            f"SCENE: {what}\n\n"
            f"COMPOSITION: {keep} " + ("The lowest third of the picture is covered by a dialogue box in the game, so keep it simple and put nothing important there. " if box else "") +
            "The picture fills the whole frame from edge to edge, no border.\n\n"
            "Do not draw any text, letters, numbers, logos, club badges, sponsor marks, speech bubbles or user interface. No real buildings, no real people.")


CARD = ("A big title is written across the middle of the picture in the game, so keep a calm, darker area in the middle and put the interesting things to the left, the right and the top.")
team("story", "ภาพเนื้อเรื่อง", "ฉากเปิดเรื่อง ฉากไขปริศนา และการ์ดจบบท", "#0b7285", [
    ("1-home", "เนื้อเรื่อง", "ห้องนั่งเล่นของพระเอก (ฉากเปิดและฉากจบ)", "scene-home.jpg", scene(
        "the small cosy living room of a football fan late at night, nobody in it. Dark blue patterned wallpaper, a window with the moon and city roofs, a worn sofa arm at the far left edge, a floor lamp switched off, "
        "a shelf with a few plain gold cups and an old football, snack bags and a mug on the floor, a plain rug. A wide low wooden TV cabinet stands against the wall right of the centre. Its top is EMPTY and the wall above it is EMPTY, lit by a soft blue glow.",
        "same layout as the attached picture: the window left of the centre, the empty wooden cabinet right of the centre with its top edge at two thirds of the height. IMPORTANT: draw no television and no scarf, the game puts them on the cabinet and on the wall.", rough=True)),
    ("2-odd", "เนื้อเรื่อง", "สนามทั่วอังกฤษเริ่มเพี้ยน", "scene-odd.jpg", scene(
        "a strange wave of magic light rolls over a whole country at night, seen from high in the air. Football grounds are scattered over dark green hills between small towns and rivers, and each one is just being transformed where the light touches it: "
        "one becomes a candy factory with striped lollipops, one a 1960s rock city with a giant red guitar, one a red devil theatre with horns and lava, one an ice palace, one a fortress with cannons. "
        "In the sky a huge swirl of television static, red and light blue, sends down the light rays.",
        "the swirl at the top in the middle, the changing grounds spread over the upper two thirds from left to right, each one clearly different and easy to recognise.")),
    ("3-var", "เนื้อเรื่อง", "ห้อง VAR กับเงาคนลึกลับ", "scene-var.jpg", scene(
        "the secret video control room. A whole wall of glowing old monitors showing green football pitches and static, cables hanging everywhere, a long control desk with coloured buttons, a big red lamp. "
        "In front of the monitors sits a mysterious man in a high-backed chair, turned to the viewer, ONLY a black silhouette against the light: round head with two wild tufts of hair at the sides, a headset, two small round glasses shining white, a whistle shining gold at his mouth. His face cannot be seen.",
        "the silhouette right of the centre, large, from the chest up above the lowest third. The left third shows only darker monitors, because the hero's picture is put there in the game.", rough=True)),
    ("4-clip", "เนื้อเรื่อง", "คลิปที่หายไป ล้ำหน้าหนึ่งหัวแม่เท้า", "scene-clip.jpg", scene(
        "a dramatic freeze-frame from a football match, camera very low at the grass, seen exactly from the side. Only the lower legs of two players are in the picture, both running to the right. "
        "In front, large: the attacker's leg with a plain black sock and a black boot, foot stretched forward to the right. Behind him, a little smaller: the defender's leg with a plain white sock and a golden boot. "
        "The tip of the attacker's boot is just a tiny bit further to the right than the tip of the defender's boot. A plain black and white football is in the air at the left. Flying bits of grass, blurred crowd and floodlights behind.",
        "both boot tips near the centre of the picture, side by side and clearly visible, with free space to the right of them. Draw no lines on the picture, the game draws the offside lines. The grass surface is a flat horizontal line at two thirds of the height.", rough=True)),
    ("5-north", "เนื้อเรื่อง", "การ์ดจบบทที่ 1 บุกแดนเหนือ", "scene-ch1.jpg", scene(
        "the north after the battle, peaceful early dawn over a river. From left to right: the chimneys of a candy factory with pink smoke fading away, a giant red guitar leaning broken over an old brick music street, "
        "a huge riveted steel arch bridge in the mist, crooked roofs with black cats sleeping under a pale moon. Torn plain scarves and confetti blow in the wind.", CARD, False)),
    ("6-south", "เนื้อเรื่อง", "การ์ดจบบทที่ 2 บุกลงใต้", "scene-ch2.jpg", scene(
        "the south after the battle, golden sunset. From left to right: a dark villain mansion with a broken gate and a tilted lion statue, a round brick fortress with bent cannons and white smoke, "
        "a golden rooster statue hanging crooked on top of a round wooden arena, an ice palace melting into small waterfalls. White feathers and snowflakes drift through the air.", CARD, False)),
    ("7-manchester", "เนื้อเรื่อง", "การ์ดจบบทที่ 3 ศึกแมนเชสเตอร์", "scene-ch3.jpg", scene(
        "one city split into two halves after a gigantic battle. On the left a red devil theatre with huge horns, dying flames and cooling lava. On the right a golden flying viking ship with torn sky-blue sails, crashed into golden towers above the clouds. "
        "Red and light-blue light meet in the middle in a rainy night sky with one last bolt of lightning. At the bottom in the middle, small, an open steel door in the ground with white light coming out.", CARD, False)),
    ("8-end", "เนื้อเรื่อง", "การ์ดจบบริบูรณ์ ทุกสนามกลับเป็นปกติ", "scene-end.jpg", scene(
        "a bright happy morning. The whole country is back to normal: ordinary friendly football grounds with green pitches between small brick towns, hills and rivers, seen from high in the air under a big blue sky with soft clouds and a rainbow. "
        "Old television sets with cracked screens lie in the grass at the front left, flowers growing out of them, and a lonely silver whistle hangs on a branch at the front right. Paper streamers and confetti in many colours float in the air.", CARD, False)),
])


# ---------------------------------------------------------------- the first four bosses with a costume and a face of their own (their old faces were too close to real people)
def newboss(look, a, b):
    return ("Character art for a 2D beat 'em up game: two half-body portraits of the same NEW boss, side by side in one wide 16:9 landscape picture. "
            "The attached picture shows two OTHER bosses of the same game. Use it only for the drawing style: detailed pixel art, crisp pixels, dark outline, strong light and shade, funny cartoon proportions. Do not copy those two characters.\n\n"
            f"WHO HE IS: {look}\n\n"
            f"FACE: he is {FAKE} Not a footballer, not a coach, not a celebrity. "
            "A silly cartoon caricature with strongly exaggerated features and a big readable expression, never a realistic face.\n\n"
            f"LEFT PORTRAIT, before the fight: {a}\n"
            f"RIGHT PORTRAIT, after losing the fight: {b} Slapstick and funny: a small bump or a sticking plaster and messy clothes are fine, no blood and no real wounds.\n\n"
            "LAYOUT: both portraits show him from the waist up, the same size, body and face turned to the LEFT (three-quarter view). "
            "The whole head, hair, headwear, hands and elbows are visible with free space above and at the sides; only the waist is cut off, by the bottom edge of the picture. "
            "Leave a wide empty gap between the two portraits, nothing overlaps or touches.\n\n"
            "BACKGROUND: one flat, solid, bright green colour everywhere (green screen), with no gradient, no floor, no shadow, no scenery, no frame, and no green light on the character. No green on the character himself.\n\n"
            "Do not draw any text, letters, numbers, logos, club badges, sponsor marks, speech bubbles, glow or effects, and no other people.")


team("newboss", "บอส 4 ตัว หน้าใหม่", "ดีไซน์ใหม่ให้เป็นตัวการ์ตูนเต็มตัว ไม่เหมือนคนจริง ส่ง 4 ภาพนี้ก่อน แล้วค่อยทำแผ่นท่าทางจากภาพที่ได้", "#e03131", [
    (f"{k}-new", "ภาพบอส", th, "style-bosses.jpg", newboss(*x)) for k, th, *x in [
        ("devil", "กัปตันขี้บ่น (ด่านเจ้าแดง)",
         "the over-dramatic star actor and captain of a devil theatre. A round, chubby-cheeked red-nosed face, a long thin curled-up stage moustache, a tiny pointed chin beard, wild black hair standing up like flames, a headband with two crooked toy devil horns, thick stage make-up eyebrows. Plain red football shirt, a short tattered black theatre cape, a plain white captain's armband.",
         "acting as if he was terribly wronged, mouth wide open, one hand on his forehead, the other arm stretched out with an open palm.",
         "sulking like a child, lower lip pushed out, big tears, one toy horn broken off and hanging, the moustache drooping, the armband slipping down to his wrist."),
        ("rock", "ยักษ์สีแดง (ด่านเจ้าหง)",
         "a gigantic, very calm 1960s rock-and-roll star, as wide as a wall. An enormous shiny black quiff hairstyle, big bushy sideburns, NO beard, a huge square chin with a dimple, small round dark sunglasses, a red leather jacket with fringes on the sleeves over a plain red football shirt, a plain guitar strap across his chest.",
         "completely sure of himself, chin up, a small superior smile, both arms raised to call for applause.",
         "dazed, jaw hanging open, the quiff exploded as if electrified, the sunglasses crooked with one cracked lens showing a rolling eye, the guitar strap snapped, both arms hanging limp."),
        ("cannon", "โค้ชทีมนางเอก (ด่านไอ้ปืน)",
         "the vain and overthinking commander of a cannon fortress, a toy-soldier general. A very long thin face with a giant hooked nose, a monocle, a small waxed grey moustache, neat silver-grey hair under a tall black soldier hat with a red plume, a black military coat with gold cords and big shoulder pads, a folded plain paper plan in his belt.",
         "striking a thinker's pose, eyes closed, a smug little smile, one gloved hand on his chin and the other arm folded under it.",
         "the tall hat crushed and smoking, face black with soot, the monocle dangling, hair standing on end, eyes wide in panic, both hands grabbing his own head."),
        ("ice", "เจ้าหนาว (ด่านสิงคาเฟ่)",
         "the sleepy, always freezing young prince of an ice palace. Spiky pale-blue hair like icicles, a round boyish face with a giant round pink nose, heavy eyelids with dark rings, a small crooked ice crown, fluffy white earmuffs, a far too long thick blue-and-white knitted scarf wrapped many times around his neck, plain royal-blue football shirt.",
         "hugging himself and shivering, yet looking coolly down his nose with a tiny smirk, a little puff of cold breath at his mouth.",
         "sneezing miserably, eyes squeezed shut, the nose bright red, the ice crown melting and dripping, one earmuff missing, tangled up in his own scarf."),
    ]])

# ---------------------------------------------------------------- full-body pose sheets of the four new bosses, after their portraits
def newpose(look, poses):
    return ("Pixel-art sprite sheet for a 2D side-scrolling beat 'em up (detailed 16-bit arcade style, crisp pixels, dark outline). "
            "The attached picture shows one boss as two half-body portraits: in good shape on the left, beaten on the right. "
            "Draw this same boss as a FULL-BODY game sprite from head to shoes, with exactly the same face, hair, headwear, clothes, colours and cartoon style as the LEFT portrait. "
            "Head slightly bigger than real life so that the face is easy to read.\n\n"
            f"Character: {FAKE} {look}\n\n"
            "Background: one flat, solid, bright green colour everywhere (green screen), no gradient, no floor, no shadow, no green on the character. "
            "No text, no labels, no numbers, no logos, no badges, no brand marks, no visual effects, no smoke, no ball and no other objects (they are added in the game).\n\n"
            f"Layout: one wide landscape picture, 4 columns x 2 rows, 8 poses, {GRID.replace('white space', 'green space')}\n{poses}\n\n"
            "His size, face, hair, headwear and clothes are exactly the same in all 8 poses, and he wears his headwear in every pose. Do not crop any hand, foot or headwear.")


NEW4 = [
    ("devil", "กัปตันขี้บ่น (เจ้าแดง)", 1,
     "The over-dramatic star actor of a devil theatre: stout, with a round belly and strong short legs, round red nose, long thin curled moustache, small pointed chin beard, wild black hair, red headband with two red toy devil horns, plain red football shirt, short tattered black cape knotted at the neck, a plain white armband on his upper arm, white shorts, black socks, black boots."),
    ("rock", "ยักษ์สีแดง (เจ้าหง)", 2,
     "The gigantic, very calm rock-and-roll star, as wide as a wall: very tall, huge shoulders, long legs, enormous shiny black quiff, bushy sideburns, no beard, huge square chin, small round dark sunglasses, red leather jacket with fringes on the sleeves over a plain red shirt, brown guitar strap across his chest, dark red trousers with a black belt, black boots."),
    ("cannon", "โค้ชทีมนางเอก (ไอ้ปืน)", 3,
     "The vain toy-soldier general: tall and thin, long face with a big hooked nose, monocle, curled grey moustache, grey hair, tall black soldier hat with a red feather, black military coat with gold cords and gold fringed shoulder pads, white gloves, brown belt with a folded plain paper tucked in it, black trousers with a thin red side stripe, high black boots."),
    ("ice", "เจ้าหนาว (สิงคาเฟ่)", 4,
     "The sleepy, always freezing ice prince: slim body, round boyish face, big round pink nose, heavy eyelids, spiky pale-blue icicle hair, small crooked ice crown, fluffy white earmuffs, a very long blue-and-white striped knitted scarf around his neck, plain royal-blue football shirt with white sleeve edges, white shorts, royal-blue socks, black boots."),
]
_ACT = {k: (a, b) for k, _, _, _, a, b in FOUR}
_ACT["devil"] = (("fighting stance, fists up, chin up, offended", "strong side-foot kick to the left, leg fully extended", "taunt: back of one hand on his forehead, the other arm stretched out with an open palm, wailing like a stage actor"), _ACT["devil"][1])
_ACT["cannon"] = (_ACT["cannon"][0], ("hat pushed crooked, both hands grabbing his own head, screaming",) + _ACT["cannon"][1][1:])
team("newpose", "บอส 4 ตัว หน้าใหม่ ท่าทางเต็มตัว", "ใช้ในฉากสู้ ให้ตรงกับภาพครึ่งตัวที่เพิ่งทำ คนละ 2 แผ่น", "#e03131", [
    (f"{k}-pose-{x}", "บอส", f"{th} แผ่น {x.upper()} {'ท่าพื้นฐาน' if x == 'a' else 'ท่าโจมตีและท่าโกรธ'}", f"newboss-{n}.jpg", newpose(look, (BASIC if x == "a" else MORE).format(*_ACT[k][x == "b"])))
    for k, th, n, look in NEW4 for x in "ab"])

# sheets that have been generated and are in the game; they keep their numbers but leave the page
# (newcastle-1-quay stays: the game uses the earlier magpie-nest street, the quay is optional)
# "redraw" was never drawn: "newpose" replaces it, from the new faces
DONE = {"redraw", "newboss", "story", "portrait", "arsenal", "chelsea", "iron", "cat", "bird", "lfc", "manu", "liverpool", "everton", "newcastle"}
KEEP = set()
DONE_IDS = {"form-gold-a", "form-gold-b", "form-gold-d", "scene-gold-e", "scene-gold-f", "scene-gold-g", "super-gold",  # the scene and the super are made from the form sheets
            "villa-boss", "villa-minion-a", "villa-minion-b", "spurs-boss", "spurs-minion-a", "spurs-minion-b", "city-boss", "city-minion-a", "city-minion-b",
            "sunderland-boss", "sunderland-minion-a", "sunderland-minion-b",
            "form-oni-a", "form-oni-b", "form-oni-d", "scene-oni-e", "scene-oni-f", "scene-oni-g", "down-oni", "super-oni",
            "form-bio-a", "form-bio-b", "form-bio-d", "scene-bio-e", "scene-bio-f", "scene-bio-g", "down-bio", "super-bio",
            "form-rider-a", "form-rider-b", "form-rider-c", "form-rider-d", "extra-celebrity-fan", "extra-news-anchor", "extra-ex-player", "extra-tv-uncle", "extra-tv-stand", "extra-tv-set", "extra-stats-guru", "extra-stats-stand",
            "sunderland-1-alley", "sunderland-2-shrine", "sunderland-3-pitch", "villa-1-garden", "villa-2-hall", "villa-3-pitch",
            "spurs-1-farm", "spurs-2-coop", "spurs-3-ring", "city-1-harbour", "city-2-cabin", "city-3-deck",
            "var-1-room", "var-boss", "var-minion-a", "var-minion-b", "belt-a", "belt-b", "belt-c", "form-oni-c", "form-bio-c", "form-gold-c",  # walks are made from the ordinary ones
            "extra-keyboard-troll", "extra-keyboard-coach", "down-gold", "items-things", "items-animals"}  # finished one by one


def main(out):
    for t in T:
        for i in t["items"]:
            if i["id"] == "sunderland-minion-b":  # the one woman
                i["text"] = i["text"].replace("on his back", "on her back")
    os.makedirs(out, exist_ok=True)
    n = 0
    for t in T:
        for i in t["items"]:
            n += 1
            i["n"] = n
            if i["id"] in DONE_IDS or (t["key"] in DONE and i["id"] not in KEEP):
                continue
            with open(f"{out}/{n:02d}-{i['id']}.txt", "w") as f:
                f.write(i["text"] + "\n")
    with open(f"{out}/prompts.json", "w") as f:
        left = [dict(t, items=[i for i in t["items"] if i["id"] not in DONE_IDS and (t["key"] not in DONE or i["id"] in KEEP)]) for t in T]
        left = [t for t in left if t["items"]]
        first = ["newpose", "newboss", "arsenal", "chelsea", "redraw", "story", "portrait", "iron", "cat", "bird", "lfc", "items", "form", "super", "scene", "down", "extra", "sunderland", "villa", "spurs", "city"]  # newest request on top, then teams that only miss their characters
        left.sort(key=lambda t: first.index(t["key"]) if t["key"] in first else 99)  # the numbers stay
        for t in left:
            t["items"].sort(key=lambda i: ["gold", "oni", "bio"].index(i["id"].split("-")[1]) if t["key"] in ("form", "super", "scene", "down") else 0)
        json.dump(left, f, ensure_ascii=False, indent=1)
    print({t["key"]: len(t["items"]) for t in left})


if __name__ == "__main__":
    main(sys.argv[1])
