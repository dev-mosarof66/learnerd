import { forMode, g, l, sp, w } from '../item-builders';

export const ieltsItems = forMode('ielts', [
  // Grammar · A1 (level 0)
  g('ie-g-01', 0, 'There ', ' a park near my house.', ['is', 'are', 'be', 'am'], 0),
  g('ie-g-02', 0, 'My brother ', ' at a bank in Dhaka.', ['work', 'works', 'working', 'is work'], 1),
  g('ie-g-03', 0, 'I usually go to school ', ' bus.', ['in', 'on', 'by', 'with'], 2),
  g('ie-g-04', 0, 'I want to buy ', ' orange.', ['a', 'much', 'many', 'an'], 3),
  g('ie-g-05', 0, 'We ', ' English on Mondays and Wednesdays.', ['study', 'studies', 'studying', 'to study'], 0),
  g('ie-g-06', 0, 'The library is closed ', ' Sunday.', ['in', 'at', 'on', 'to'], 2),

  // Grammar · A2 (level 1)
  g('ie-g-07', 1, 'Yesterday Karim ', ' his grandparents in Sylhet.', ['visit', 'visits', 'visited', 'has visited'], 2),
  g('ie-g-08', 1, 'This city is much ', ' than my village.', ['busier', 'busy', 'busiest', 'most busy'], 0),
  g('ie-g-09', 1, 'Many people use public transport ', ' it is cheaper than driving.', ['but', 'because', 'so', 'although'], 1),
  g('ie-g-10', 1, 'I ', " never been to Cox's Bazar.", ['was', 'has', 'did', 'have'], 3),
  g('ie-g-11', 1, 'You ', ' wear a seat belt in the car. It is the law.', ['can', 'must', 'might', 'would'], 1),
  g('ie-g-12', 1, 'Where ', ' you go on holiday last year?', ['were', 'have', 'did', 'do'], 2),

  // Grammar · B1 (level 2)
  g('ie-g-13', 2, 'If the government ', ' more trees, the air in our cities would be cleaner.', ['planted', 'plants', 'will plant', 'has planted'], 0),
  g('ie-g-14', 2, 'The new bridge ', ' in 2019.', ['built', 'was built', 'has built', 'is building'], 1),
  g('ie-g-15', 2, 'Online courses are popular. ', ', some students find it hard to stay motivated.', ['Therefore', 'Because', 'However', 'For example'], 2),
  g('ie-g-16', 2, 'Regular exercise can ', ' the risk of heart disease.', ['decline', 'fall', 'drop', 'reduce'], 3),
  g('ie-g-17', 2, 'The teacher ', ' I spoke to yesterday gave me some useful advice.', ['who', 'which', 'whose', 'where'], 0),
  g('ie-g-18', 2, 'By the time we arrived at the station, the train ', '.', ['has already left', 'had already left', 'already leaves', 'is already leaving'], 1),

  // Grammar · B2 (level 3)
  g('ie-g-19', 3, 'The number of cars on the roads has ', ' dramatically over the past decade.', ['raised', 'risen', 'rose', 'arisen'], 1),
  g('ie-g-20', 3, 'Many graduates move to the capital ', ' the high cost of living there.', ['although', 'however', 'despite', 'even though'], 2),
  g('ie-g-21', 3, 'If I ', ' about the traffic, I would have left home earlier.', ['knew', 'would know', 'have known', 'had known'], 3),
  g('ie-g-22', 3, 'Governments should invest more in renewable energy in order to ', ' climate change.', ['tackle', 'solve up', 'handle with', 'deal'], 0),
  g('ie-g-23', 3, 'She is used to ', ' long hours, so the new job does not worry her.', ['work', 'working', 'be working', 'have worked'], 1),
  g('ie-g-24', 3, 'Working from home can help employees achieve a better work-life ', '.', ['equality', 'scale', 'balance', 'measure'], 2),

  // Grammar · C1 (level 4)
  g('ie-g-25', 4, 'Rarely ', ' such a sharp rise in housing prices in so short a time.', ['we have seen', 'have we seen', 'we saw', 'did we saw'], 1),
  g('ie-g-26', 4, 'Had the council ', ' the warnings, the flooding could have been avoided.', ['heed', 'heeding', 'to heed', 'heeded'], 3),
  g('ie-g-27', 4, 'The proposal was rejected, ', ' was hardly surprising given its cost.', ['that', 'what', 'which', 'it'], 2),
  g('ie-g-28', 4, 'Critics argue that the policy has had a ', ' effect on small businesses, forcing many of them to close.', ['detrimental', 'beneficial', 'negligible', 'favourable'], 0),
  g('ie-g-29', 4, 'Such ', ' the demand for the course that extra classes had to be added.', ['were', 'was', 'did', 'had'], 1),
  g('ie-g-30', 4, 'Little ', ' that the decision would change their lives so dramatically.', ['they realised', 'do they realised', 'they did realise', 'did they realise'], 3),

  // Listening · A1 (level 0)
  l('ie-l-01', 0, 'Where does Tania live?', 'Hello, my name is Tania. I live in a small flat near the river.', ['Near the river', 'Near the station', 'Near the school'], 0),
  l('ie-l-02', 0, 'What time does the class start?', 'The English class starts at nine thirty in the morning. Please come early.', ["At nine o'clock", 'At nine thirty', 'At ten thirty'], 1),
  l('ie-l-03', 0, 'How does Imran go to work?', 'Imran does not drive. He goes to work by train every day.', ['By car', 'By bus', 'By train'], 2),

  // Listening · A2 (level 1)
  l('ie-l-04', 1, 'How many nights does the caller want to stay?', 'Good afternoon. I would like to book a double room for three nights, from the fourteenth of May, please.', ['Two', 'Three', 'Four'], 1),
  l('ie-l-05', 1, "How does the caller spell her surname?", 'My name is Nadia Rahman. My surname is spelt R, A, H, M, A, N.', ['Rahman', 'Rahmen', 'Raman'], 0),
  l('ie-l-06', 1, 'Where will the group meet after lunch?', 'After lunch, we will meet again at the main gate, not at the museum entrance. Please be there by two fifteen.', ['At the museum entrance', 'At the café', 'At the main gate'], 2),

  // Listening · B1 (level 2)
  l('ie-l-07', 2, 'Why is the library closing early on Friday?', "Just a reminder that the library will close at four o'clock this Friday instead of eight. This is because the staff are having a training day. Normal opening hours return on Saturday.", ['Because of building work', 'Because of staff training', 'Because of a public holiday'], 1),
  l('ie-l-08', 2, 'How much does the course cost for students?', 'The cooking course costs forty-five pounds for adults. Students and anyone over sixty pay thirty pounds, and children under twelve can join for free.', ['Thirty pounds', 'Forty-five pounds', 'Fifteen pounds'], 0),
  l('ie-l-09', 2, 'What does the guide advise people to bring on the walk?', "The walk takes about three hours. You won't need to bring food, as we'll stop at a café on the way, but the weather can change quickly, so I'd advise bringing a waterproof jacket.", ['Some food', 'A map', 'A waterproof jacket'], 2),

  // Listening · B2 (level 3)
  l('ie-l-10', 3, 'What is the main point of the talk?', 'Many people assume that cities are bad for the environment. However, because city residents live closer together, they often use less energy per person for transport and heating than people in rural areas. So, in some ways, well-planned cities may actually be greener.', ['Cities are always worse for the environment', 'Well-planned cities can be more environmentally friendly', 'Rural areas use less energy for heating'], 1),
  l('ie-l-11', 3, 'What has changed about the planning meeting?', "The planning meeting was originally set for Tuesday the ninth in room twelve. It will still be on Tuesday at the same time, but we've had to move it to the larger room on the third floor, as more people are coming.", ['The day', 'The time', 'The room'], 2),
  l('ie-l-12', 3, "What is the speaker's view of the new bus timetable?", 'The new bus timetable has more services in the morning, which is clearly good news for commuters. But cutting the late-evening buses was, in my view, a mistake, because shift workers now have no way to get home.', ['Part of it was a mistake', 'It is an improvement in every way', 'It should be cancelled completely'], 0),

  // Listening · C1 (level 4)
  l('ie-l-13', 4, 'What does the lecturer say about the early studies?', 'Early research suggested that bilingual children were slower to develop language skills. More recent studies, however, have shown that these findings were largely the result of poor research design, since the children were often tested only in their weaker language. When both languages are taken into account, the difference largely disappears.', ['They proved that bilingual children learn more slowly', 'They were flawed in the way children were tested', 'They only studied children from one country'], 1),
  l('ie-l-14', 4, 'According to the speaker, what is the main obstacle to recycling more plastic?', "It is often said that people simply don't bother to recycle. In fact, surveys show that most households are willing to sort their waste. The real difficulty lies further along the chain: many types of plastic are too costly to process, so even when they are collected, a large proportion ends up in landfill anyway.", ['People are unwilling to sort their waste', 'There are not enough collection points', 'Processing many types of plastic is too expensive'], 2),
  l('ie-l-15', 4, "What is the speaker's attitude towards remote working?", 'Supporters of remote working point to shorter commutes and greater flexibility, and those benefits are real. Yet I would argue that we have underestimated what is lost: the informal conversations through which junior staff learn. My view is not that we should abandon remote work, but that companies need to create deliberate opportunities for that kind of learning.', ['Supportive, but with reservations', 'Completely opposed to it', 'Enthusiastic without any reservations'], 0),

  // Speaking · Part 1 style (level 1)
  sp('ie-s-01', 1, 'Tell me about your hometown and what you like most about living there.'),
  sp('ie-s-02', 1, 'What do you usually do at the weekend, and who do you spend it with?'),

  // Speaking · Part 2 style (level 2)
  sp('ie-s-03', 2, 'Describe a teacher who influenced you: who they were, what they taught you and why you still remember them.'),
  sp('ie-s-04', 2, 'Describe a place you have visited that you would like to go back to, and explain why.'),

  // Speaking · Part 3 style (level 3)
  sp('ie-s-05', 3, 'Some people think technology has made us less sociable; to what extent do you agree, and why?'),
  sp('ie-s-06', 3, 'Should governments spend more money on public transport or on building new roads, and what are the reasons for your view?'),

  // Writing · Task 2 style (level 2)
  w('ie-w-01', 2, 'Some people believe that university education should be free for all students. Do you agree or disagree? Give reasons for your opinion.', 40, 90, ['agree', 'university', 'free', 'because', 'opinion']),
  w('ie-w-02', 2, 'More and more people are now working from home. What are the advantages and disadvantages of this trend?', 40, 90, ['advantage', 'disadvantage', 'home', 'because', 'however']),
]);
