.pragma library
// First aid reference. Based on common public guidance (ERC / AHA style). Not a substitute for training or professional care.
var TOPICS = [
  { name: "CPR adult", sub: "Cardiac arrest, hands and breaths",
    text: "<b>Not a substitute for professional care. Call 112 (EU) or your local emergency number.</b>\n\n" +
      "<b>1. Check safety.</b> Make sure the area is safe for you.\n" +
      "<b>2. Check response.</b> Tap the shoulders and shout. No response and no normal breathing (gasping does not count) means cardiac arrest.\n" +
      "<b>3. Call 112</b> or ask someone to call. Ask someone to bring an AED (defibrillator) if one is nearby.\n" +
      "<b>4. Compressions.</b> Place the heel of one hand on the centre of the chest, on the lower half of the breastbone. Put the other hand on top, fingers interlaced. Keep arms straight with shoulders over your hands.\n" +
      "• Push at least 5 cm deep, at 100 to 120 per minute (the rhythm of “Stayin’ Alive”).\n" +
      "• Let the chest rise fully between compressions.\n" +
      "<b>5. Breaths.</b> After 30 compressions, give 2 rescue breaths: tilt the head back, lift the chin, pinch the nose and breathe for about 1 second until the chest rises. If you cannot or will not give breaths, do compressions only.\n" +
      "<b>6. AED.</b> Switch it on and follow the voice prompts. Attach the pads to bare skin and stand clear while it analyses and shocks.\n" +
      "<b>7. Continue</b> until help arrives, the person breathes normally, or you are exhausted. Swap rescuers about every 2 minutes if you can." },

  { name: "CPR child", sub: "Children (about 1 to puberty) and infants",
    text: "<b>Same sequence:</b> check, call 112, start CPR, use an AED.\n\n" +
      "<b>Child (roughly 1 year to puberty)</b>\n" +
      "• Compress with the heel of one or two hands to about one third of chest depth (about 5 cm).\n" +
      "• Alone: 30 compressions to 2 breaths. Two rescuers: 15 compressions to 2 breaths.\n\n" +
      "<b>Infant (under 1 year)</b>\n" +
      "• One rescuer: two fingers in the centre of the chest, just below the nipple line, about 4 cm deep.\n" +
      "• Two rescuers: two thumbs pressing the centre of the chest, hands encircling the chest.\n" +
      "• Alone: 30 compressions to 2 breaths. Two rescuers: 15 to 2.\n" +
      "• Breaths: cover the infant’s nose and mouth with your mouth and give small puffs, just enough to make the chest rise." },

  { name: "Choking", sub: "Back blows, thrusts, infants",
    text: "<b>Mild: the person can cough, speak or breathe.</b> Encourage them to keep coughing. Do not hit their back or give thrusts yet.\n\n" +
      "<b>Severe: silent, cannot cough, speak or breathe.</b>\n\n" +
      "<b>Adult or child over 1</b>\n" +
      "• Lean them forward and give up to 5 sharp back blows between the shoulder blades with the heel of your hand.\n" +
      "• If still blocked, give up to 5 abdominal thrusts: stand behind, make a fist just above the navel and below the breastbone, and pull sharply inward and upward.\n" +
      "• Alternate 5 back blows and 5 thrusts until the object comes out or the person becomes unresponsive.\n\n" +
      "<b>Infant under 1</b>\n" +
      "• Support the head, face down along your forearm, and give 5 back blows.\n" +
      "• Turn over and give 5 chest thrusts with two fingers in the centre of the chest.\n" +
      "• Never use abdominal thrusts on an infant.\n\n" +
      "<b>If they become unresponsive:</b> lower them to the floor, call 112 and start CPR. Look in the mouth before each set of breaths and remove only an object you can see." },

  { name: "Bleeding", sub: "Pressure, tourniquets, nosebleeds",
    text: "<b>Apply firm direct pressure</b> with the cleanest cloth you have, or your hand. Press hard and keep pressing for at least 10 minutes. Do not lift the dressing to look.\n" +
      "• If blood soaks through, add more dressing on top. Do not remove the first layer.\n" +
      "• Raise the limb above the heart if it is not broken.\n" +
      "• Once bleeding slows, wrap a pressure bandage firmly over the dressing.\n\n" +
      "<b>Severe bleeding from a limb that will not stop:</b> use a tourniquet if you have one. Place it 5 to 7 cm above the wound, never over a joint, tighten until bleeding stops, and note the time. Do not loosen it. Call 112.\n\n" +
      "<b>Embedded object:</b> do not remove it. Pad around it and stabilise it.\n\n" +
      "<b>Nosebleed:</b> sit leaning forward, not back, and pinch the soft part of the nose for 10 minutes.\n\n" +
      "<b>Chest or head wound with bleeding:</b> call 112 straight away." },

  { name: "Burns", sub: "Cooling, covering, when to get help",
    text: "<b>Cool it.</b> Run cool (not iced) water over the burn for at least 20 minutes, ideally within 3 hours of the injury.\n\n" +
      "<b>Remove</b> rings, watches and tight clothing near the burn before swelling starts, unless they are stuck to it.\n\n" +
      "<b>Cover</b> loosely with cling film or a clean, non-fluffy dressing.\n\n" +
      "<b>Do not</b> burst blisters, apply butter, toothpaste, ice or fluffy cotton.\n\n" +
      "<b>Pain relief:</b> paracetamol or ibuprofen if suitable for the person.\n\n" +
      "<b>Call 112 or go to hospital</b> for burns larger than the person’s palm, burns to the face, hands, feet, genitals or a major joint, deep or charred burns, burns that go all the way round a limb, electrical burns, and burns in babies, children and older people.\n\n" +
      "<b>Chemical burns:</b> brush off dry chemicals, then rinse with plenty of water for 20 minutes or more." },

  { name: "Fractures", sub: "Splinting, circulation, open breaks",
    text: "<b>Signs:</b> pain, swelling, bruising, deformity, or being unable to use the limb.\n\n" +
      "<b>Do not</b> straighten a deformed limb or push a bone back in.\n\n" +
      "<b>Immobilise.</b> Support the injured part in the position you found it. Pad the splint and place it above and below the joints. A rolled jacket, a board or a rigid stick will do.\n\n" +
      "<b>Check circulation</b> beyond the injury every 10 minutes: skin colour, warmth, pulse and feeling. Loosen the splint if fingers or toes turn pale, blue or numb.\n\n" +
      "<b>Cold.</b> Wrap a cold pack in cloth and apply it to reduce swelling. Never place ice directly on skin.\n\n" +
      "<b>Open fracture</b> (bone visible, or a wound over the break): cover with a clean dressing, control bleeding, do not push the bone back.\n\n" +
      "<b>Suspected spine or head injury:</b> keep the head and neck still and call 112. Do not move the person unless they are in immediate danger.\n\n" +
      "<b>Hip, pelvis or several fractures:</b> call 112 and do not let the person walk." },

  { name: "Shock", sub: "Signs, position and warmth",
    text: "<b>Signs:</b> pale, cold, clammy skin, weak and fast pulse, fast breathing, confusion, drowsiness, nausea and thirst.\n\n" +
      "<b>Common causes:</b> serious injury, heavy bleeding, burns, severe allergy, heart attack, heavy vomiting or diarrhoea, serious infection.\n\n" +
      "<b>Do</b>\n" +
      "• Call 112.\n" +
      "• Lay the person down and raise the legs about 30 cm, unless you suspect a head, neck, spine or leg injury, or they are struggling to breathe. In that case keep them sitting or half-upright.\n" +
      "• Keep them warm with a blanket, but not overheated.\n" +
      "• Control any bleeding and keep them still and calm.\n" +
      "• Watch breathing closely. If unresponsive but breathing, use the recovery position.\n\n" +
      "<b>Do not</b> give food or drink, especially if they may need surgery or are drowsy." },

  { name: "Hypothermia", sub: "Cold exposure, gentle rewarming",
    text: "<b>Stages:</b> mild (shivering, numb hands, clumsy movement), moderate (shivering may stop, confusion, slurred speech, drowsiness), severe (unresponsive, very slow breathing, may look dead).\n\n" +
      "<b>Do</b>\n" +
      "• Get out of wind and wet. Remove wet clothing and replace with dry layers. Cover the head and neck.\n" +
      "• Insulate from the ground and wrap in blankets or a sleeping bag.\n" +
      "• Warm the trunk first: chest, armpits, groin and neck.\n" +
      "• Give warm, sweet drinks only if the person is fully awake and can swallow.\n" +
      "• Handle gently. Rough handling can trigger dangerous heart rhythms.\n\n" +
      "<b>Do not</b> rub limbs, give alcohol, or rewarm quickly in a hot bath.\n\n" +
      "<b>Severe, or unresponsive:</b> call 112. If not breathing normally, start CPR and continue until help arrives. A cold person may still be alive." },

  { name: "Heat illness", sub: "Exhaustion and heat stroke",
    text: "<b>Heat exhaustion:</b> heavy sweating, pale skin, headache, nausea, cramps, weakness, dizziness. The person is still talking normally.\n" +
      "• Move to shade or somewhere cool, lie down and loosen clothing.\n" +
      "• Sip water or an electrolyte drink slowly if fully awake.\n" +
      "• Cool the skin with wet cloths and fan.\n\n" +
      "<b>Heat stroke (emergency):</b> confusion, agitation, slurred speech, seizures, collapse. The body temperature is above 40 °C. The skin may be hot and dry, or still sweaty.\n" +
      "• Call 112 immediately.\n" +
      "• Cool by any means: shade, remove outer clothing, pour or spray cool water on the skin, fan hard, place cold packs or wet cloths at the neck, armpits and groin.\n" +
      "• Stop active cooling once the person is improving, to avoid overcooling.\n" +
      "• Give nothing by mouth if they are confused or unconscious.\n\n" +
      "<b>Prevention:</b> drink regularly, avoid hard work in the hottest hours, wear light clothing and rest in shade." },

  { name: "Allergic reaction", sub: "Anaphylaxis and auto-injectors",
    text: "<b>Mild:</b> local itching, hives, mild swelling or a runny nose. Antihistamines may help. Watch closely for changes.\n\n" +
      "<b>Anaphylaxis (emergency).</b> Warning signs after exposure include difficulty breathing or wheezing, swelling of the lips, tongue or throat, a hoarse voice, widespread hives, vomiting, dizziness, collapse, pale and clammy skin.\n" +
      "• Call 112.\n" +
      "• If the person has an adrenaline auto-injector, help them use it: remove the cap, press firmly into the outer thigh (through clothing if needed), and hold for the time shown on the device.\n" +
      "• If they are dizzy or pale, lay them down with legs raised. If breathing is hard, sit them up instead.\n" +
      "• A second dose may be given after 5 to 15 minutes if there is no improvement and a second device is available.\n" +
      "• Be ready to start CPR if breathing or circulation fails." },

  { name: "Poisoning", sub: "Swallowed, skin, eyes and fumes",
    text: "<b>Call 112</b> if the person is unconscious, having a seizure, struggling to breathe, or you are unsure. Many countries also have a poison information centre you can call for advice.\n\n" +
      "<b>Do</b>\n" +
      "• Keep the container, tablets or plant to show responders. Note what was taken and when.\n" +
      "• On skin: remove contaminated clothing and rinse with water for 15 to 20 minutes.\n" +
      "• In the eyes: rinse with clean water for 15 to 20 minutes.\n" +
      "• If unconscious but breathing: use the recovery position.\n\n" +
      "<b>Do not</b> make the person vomit, give salt water or milk, or give anything by mouth if they are drowsy or convulsing.\n\n" +
      "<b>Carbon monoxide</b> (from a fire, generator or engine in a closed space): get everyone into fresh air, open doors and windows, and call 112." },

  { name: "Unconscious", sub: "Recovery position and breathing checks",
    text: "<b>Unconscious but breathing normally:</b> do not leave them alone. Call 112.\n\n" +
      "<b>Recovery position</b>\n" +
      "1. Kneel beside the person. Straighten the leg nearest you.\n" +
      "2. Bring the arm nearest you across the chest, palm facing up or against their cheek.\n" +
      "3. Bring the far arm across and hold the back of the hand against their cheek.\n" +
      "4. Bend the far knee, keeping the foot flat on the ground.\n" +
      "5. Roll the person toward you by pulling the bent knee.\n" +
      "6. Tilt the head back slightly so the airway stays open.\n\n" +
      "Check breathing regularly. If breathing stops, start CPR." },

  { name: "Stroke and heart", sub: "FAST signs and chest pain",
    text: "<b>FAST stroke signs</b>\n" +
      "<b>F</b>ace: ask them to smile. Does one side droop?\n" +
      "<b>A</b>rms: ask them to raise both arms. Does one drift down or stay weak?\n" +
      "<b>S</b>peech: ask them to repeat a simple phrase. Is it slurred or strange?\n" +
      "<b>T</b>ime: if you see any of these, call 112 immediately. Note when the symptoms started, because treatment works best early.\n\n" +
      "Other stroke signs: sudden severe headache, sudden vision loss in one eye, sudden confusion, sudden trouble walking or loss of balance.\n\n" +
      "<b>Do</b> keep the person calm and still, give nothing by mouth, and put them in the recovery position if unconscious but breathing. Do not drive them yourself.\n\n" +
      "<b>Heart attack signs:</b> pressure or pain in the chest that may spread to the arm, jaw or back, breathlessness, sweating, nausea. Call 112. Give aspirin only if the emergency operator advises it and the person is not allergic." }
];
