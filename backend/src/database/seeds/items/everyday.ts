import { forMode, g, l, sp, w } from '../item-builders';

export const everydayItems = forMode('everyday', [
  // Grammar · A1 (level 0)
  g('ev-g-01', 0, 'She ', ' to work by bus every day.', ['go', 'goes', 'going', 'is go'], 1),
  g('ev-g-02', 0, 'There ', ' two bottles of water in the fridge.', ['is', 'am', 'be', 'are'], 3),
  g('ev-g-03', 0, 'I bought ', ' umbrella at the market.', ['an', 'a', 'any', 'much'], 0),
  g('ev-g-04', 0, 'My brother ', ' like fish.', ["don't", "isn't", 'not', "doesn't"], 3),
  g('ev-g-05', 0, 'The shop opens ', " nine o'clock.", ['in', 'on', 'at', 'to'], 2),
  g('ev-g-06', 0, 'Excuse me, ', ' is the bus station?', ['who', 'when', 'where', 'whose'], 2),

  // Grammar · A2 (level 1)
  g('ev-g-07', 1, 'I ', ' my keys yesterday, so I called my sister.', ['lose', 'lost', 'have lost', 'losing'], 1),
  g('ev-g-08', 1, 'This bag is ', ' than that one.', ['cheap', 'cheapest', 'more cheap', 'cheaper'], 3),
  g('ev-g-09', 1, 'We were watching TV when the lights ', ' out.', ['went', 'have gone', 'go', 'goes'], 0),
  g('ev-g-10', 1, 'You ', " wear a helmet when you ride a motorbike. It's the law.", ['must', 'might', 'could', 'would'], 0),
  g('ev-g-11', 1, 'How ', ' sugar do you want in your tea?', ['many', 'lot', 'few', 'much'], 3),
  g('ev-g-12', 1, "I'm going to the pharmacy ", ' buy some medicine.', ['for', 'to', 'because', 'so'], 1),

  // Grammar · B1 (level 2)
  g('ev-g-13', 2, 'If it ', ' tomorrow, we will stay at home.', ['rains', 'will rain', 'rained', 'would rain'], 0),
  g('ev-g-14', 2, "I've lived in this flat ", ' 2019.', ['for', 'from', 'during', 'since'], 3),
  g('ev-g-15', 2, 'The woman ', ' lives next door is a nurse.', ['which', 'whose', 'who', 'what'], 2),
  g('ev-g-16', 2, 'My phone ', ' last week, so I need a new one.', ['stole', 'was stolen', 'has stolen', 'is stolen'], 1),
  g('ev-g-17', 2, "I'm not used to ", ' up so early.', ['get', 'got', 'getting', 'be getting'], 2),
  g('ev-g-18', 2, 'Could you ', ' the music down? The baby is sleeping.', ['turn', 'put', 'take', 'make'], 0),

  // Grammar · B2 (level 3)
  g('ev-g-19', 3, 'If I ', ' known about the traffic, I would have left earlier.', ['had', 'have', 'would have', 'did'], 0),
  g('ev-g-20', 3, 'She told me she ', ' the tickets the day before.', ['has booked', 'will book', 'had booked', 'books'], 2),
  g('ev-g-21', 3, 'You ', " have paid for the parking. It's free on Sundays.", ["mustn't", "needn't", "don't need", "haven't"], 1),
  g('ev-g-22', 3, 'The landlord had the boiler ', ' last month.', ['repair', 'repairing', 'repaired', 'to repair'], 2),
  g('ev-g-23', 3, "It's high time we ", ' a new fridge. This one is always breaking down.', ['bought', 'buy', 'will buy', 'have bought'], 0),
  g('ev-g-24', 3, "Sorry, I can't come tonight. Something has ", ' up at work.', ['gone', 'taken', 'got', 'come'], 3),

  // Grammar · C1 (level 4)
  g('ev-g-25', 4, 'Not only ', ' late, but he also forgot the cake.', ['he arrived', 'did he arrive', 'he did arrive', 'arrived he'], 1),
  g('ev-g-26', 4, 'Had I ', ' the forecast, I would have brought an umbrella.', ['check', 'checking', 'checked', 'to check'], 2),
  g('ev-g-27', 4, 'Hardly ', ' sat down when the phone rang.', ['I had', 'did I', 'I have', 'had I'], 3),
  g('ev-g-28', 4, "We'll have to ", ' do with the old sofa until we can afford a new one.', ['make', 'get', 'put', 'take'], 0),
  g('ev-g-29', 4, 'Should you ', ' any problems with the delivery, please contact us.', ['had', 'having', 'have', 'to have'], 2),
  g('ev-g-30', 4, 'She was on the ', ' of tears when she finally found her lost passport.', ['edge', 'verge', 'border', 'side'], 1),

  // Listening · A1 (level 0)
  l('ev-l-01', 0, 'How much is the bread?', 'The bread is two pounds fifty, please.', ['£1.50', '£2.50', '£2.15'], 1),
  l('ev-l-02', 0, 'What time does the bus leave?', 'The next bus to the city centre leaves at half past six.', ['6:30', '6:00', '7:30'], 0),
  l('ev-l-03', 0, 'Where is Ravi?', "Hi, it's Ravi. I'm at the supermarket now. I'll be home soon.", ['At home', 'At the bank', 'At the supermarket'], 2),

  // Listening · A2 (level 1)
  l(
    'ev-l-04',
    1,
    'Which platform does the train leave from?',
    'Attention, please. The ten fifteen train to Manchester will now leave from platform four, not platform two. We apologise for the change.',
    ['Platform two', 'Platform four', 'Platform ten'],
    1,
  ),
  l(
    'ev-l-05',
    1,
    'What does Ayesha want Sam to buy?',
    "Hi Sam, it's Ayesha. Can you stop at the shop on your way home? We need milk and eggs. We've still got bread, so don't buy any.",
    ['Milk and bread', 'Bread and eggs', 'Milk and eggs'],
    2,
  ),
  l(
    'ev-l-06',
    1,
    'When is the appointment now?',
    "Hello, this is the Green Street clinic. We need to move your appointment from Tuesday morning to Thursday at three o'clock. Please call us if that's a problem.",
    ['Thursday at three', 'Tuesday morning', 'Tuesday at three'],
    0,
  ),

  // Listening · B1 (level 2)
  l(
    'ev-l-07',
    2,
    "Why can't Priya come to dinner?",
    "Hey Tom, it's Priya. I'm really sorry, but I can't make dinner tonight. My car's broken down and I'm still waiting for the mechanic. Let's do it next week instead.",
    ['She is ill', 'Her car has broken down', 'She has to work late'],
    1,
  ),
  l(
    'ev-l-08',
    2,
    'What does the speaker recommend?',
    "If you're going to the market on Saturday, go early. By ten o'clock it's so crowded you can hardly move, and the best fruit has already gone.",
    ['Going before it gets busy', 'Going on Sunday instead', 'Going after ten'],
    0,
  ),
  l(
    'ev-l-09',
    2,
    'What is the problem in the flat?',
    "Hi, it's Karim from flat three. The heating's fine now, thanks for sorting that out. But there's water coming through the kitchen ceiling, and it's getting worse. Could someone come and look at it today?",
    ['The heating is broken', 'The front door is stuck', 'Water is leaking in the kitchen'],
    2,
  ),

  // Listening · B2 (level 3)
  l(
    'ev-l-10',
    3,
    'How does Neha feel about the new gym?',
    "So I finally tried the new gym on Park Road. The equipment's great, I'll give them that. But for what they charge each month, I expected the changing rooms to be a lot cleaner. I'll probably stick with my old one.",
    ['Impressed and ready to join', "Disappointed that it isn't worth the price", "Unsure because she hasn't been yet"],
    1,
  ),
  l(
    'ev-l-11',
    3,
    'What should passengers for the airport do?',
    'Good afternoon, passengers. Because of a signal failure near Riverside, all trains on this line are running up to forty minutes late. Passengers for the airport are advised to take the replacement bus from outside the main entrance, which is expected to be quicker.',
    ['Take a bus from outside the station', 'Wait for the next train', 'Change trains at Riverside'],
    0,
  ),
  l(
    'ev-l-12',
    3,
    'What does Daniel suggest about his neighbour?',
    "My neighbour offered to water my plants while I was away. Lovely of him, really. Mind you, half of them were dead when I got back, so next time I think I'll ask my sister.",
    ['He refused to help', 'He is a close friend of the family', "He didn't do the job well"],
    2,
  ),

  // Listening · C1 (level 4)
  l(
    'ev-l-13',
    4,
    "What is the speaker's overall view of the restaurant?",
    "Right, the restaurant. The food was, well, perfectly fine. Nothing you couldn't make at home. The view was stunning, mind you, and the staff couldn't have been more attentive. Whether that justifies the bill is another question. I suppose it depends on what you're paying for.",
    ['The setting and service were better than the food', 'It was excellent value for money', 'The staff spoiled an otherwise good evening'],
    0,
  ),
  l(
    'ev-l-14',
    4,
    'What is Meera suggesting?',
    "Hi Farhan, it's Meera. Look, I know you said you'd sort out the electricity bill last month, and I'm sure you meant to. But I've just had a second reminder through the door, and this one mentions a late fee. I'd rather not go through this every month, so maybe we should set up a direct debit. Ring me when you get this.",
    ['Farhan should pay the late fee on his own', 'They should pay the bill automatically from now on', 'She will move out if it happens again'],
    1,
  ),
  l(
    'ev-l-15',
    4,
    "What is the speaker's attitude to the council's decision?",
    "The council has decided to close the Hill Street library on Sundays from next month. Officially, it's to save money, although the same council has just spent a fortune redecorating its own offices. Still, weekday opening is being extended until eight, which will suit people who work. Whether that makes up for losing the one day families can actually visit together is doubtful.",
    ['Fully supportive of it', 'Neutral, with no real opinion', 'Critical, despite seeing one benefit'],
    2,
  ),

  // Speaking · A2 (level 1)
  sp('ev-s-01', 1, 'Describe your home: how many rooms it has and which room you like best.'),
  sp('ev-s-02', 1, 'Tell me what you usually eat for breakfast and where you buy your food.'),

  // Speaking · B1 (level 2)
  sp('ev-s-03', 2, 'Describe a trip you took recently: where you went, how you travelled and what you did there.'),
  sp('ev-s-04', 2, 'Your new phone stopped working after two days: explain the problem to the shop assistant and say what you want them to do.'),

  // Speaking · B2 (level 3)
  sp('ev-s-05', 3, 'Some people say it is better to shop at local markets than at big supermarkets: do you agree, and why?'),
  sp('ev-s-06', 3, 'A friend is moving to your city: advise them on the best way to get around and which area to live in, and explain your reasons.'),

  // Writing · B1 (level 2)
  w(
    'ev-w-01',
    2,
    "Your friend Nadia has invited you to her birthday dinner on Saturday, but you can't go. Write her a message: say sorry, explain why you can't come and suggest another time to meet.",
    25,
    70,
    ['sorry', 'saturday', 'birthday', 'meet'],
  ),
  w(
    'ev-w-02',
    2,
    'The washing machine in your rented flat has stopped working. Write a message to your landlord, Mr Hossain: describe the problem, say when it started and ask when someone can come to repair it.',
    25,
    70,
    ['washing machine', 'working', 'repair', 'fix'],
  ),
]);
