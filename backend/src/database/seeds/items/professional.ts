import { forMode, g, l, sp, w } from '../item-builders';

export const professionalItems = forMode('professional', [
  // Grammar · A1 (level 0)
  g('pr-g-01', 0, 'I ', ' in the sales team.', ['work', 'works', 'working', 'am work'], 0),
  g('pr-g-02', 0, 'Our office ', ' on the third floor.', ['are', 'is', 'be', 'am'], 1),
  g('pr-g-03', 0, 'Rahim ', ' his emails every morning.', ['check', 'checking', 'checks', 'is check'], 2),
  g('pr-g-04', 0, 'The team meeting is ', ' Monday.', ['in', 'at', 'to', 'on'], 3),
  g('pr-g-05', 0, '', " you free at ten o'clock?", ['Are', 'Is', 'Do', 'Does'], 0),
  g('pr-g-06', 0, 'Please send ', ' the report.', ['I', 'me', 'my', 'mine'], 1),

  // Grammar · A2 (level 1)
  g('pr-g-07', 1, 'I ', ' the client yesterday.', ['call', 'called', 'have called', 'calling'], 1),
  g('pr-g-08', 1, 'Priya is ', " a presentation right now, so she can't answer the phone.", ['give', 'gives', 'giving', 'gave'], 2),
  g('pr-g-09', 1, 'We ', ' finish this report by Friday.', ['must to', 'have', 'should to', 'have to'], 3),
  g('pr-g-10', 1, 'Can you ', ' me with this spreadsheet?', ['help', 'helping', 'helps', 'to help'], 0),
  g('pr-g-11', 1, 'The new office is ', ' than the old one.', ['big', 'bigger', 'biggest', 'more big'], 1),
  g('pr-g-12', 1, 'Could you ', ' a meeting room for Thursday?', ['book', 'make', 'take', 'do'], 0),

  // Grammar · B1 (level 2)
  g('pr-g-13', 2, 'I ', ' on this project since January.', ['work', 'worked', 'have been working', 'am working'], 2),
  g('pr-g-14', 2, "We haven't received the payment ", '.', ['already', 'yet', 'still', 'just'], 1),
  g('pr-g-15', 2, 'If the client ', ' the proposal, we will start next week.', ['accepts', 'will accept', 'accepted', 'would accept'], 0),
  g('pr-g-16', 2, "Let's ", ' the meeting until next week; half the team is away.', ['put up', 'put on', 'put out', 'put off'], 3),
  g('pr-g-17', 2, 'The sales report ', ' by the finance team every month.', ['prepares', 'prepared', 'is prepared', 'is preparing'], 2),
  g('pr-g-18', 2, 'We need to work late tonight to ', ' the deadline.', ['meet', 'catch', 'do', 'arrive'], 0),

  // Grammar · B2 (level 3)
  g('pr-g-19', 3, 'If we ', ' the order earlier, we would have received it on time.', ['placed', 'had placed', 'would place', 'have placed'], 1),
  g('pr-g-20', 3, 'She told me that the client ', ' the contract the day before.', ['has signed', 'signs', 'had signed', 'is signing'], 2),
  g('pr-g-21', 3, 'By the end of this month, we ', ' the new system in every branch.', ['will have installed', 'have been installing', 'had installed', 'installed'], 0),
  g('pr-g-22', 3, "I'm writing to follow ", ' our conversation on Tuesday.', ['out of', 'in with', 'up on', 'down on'], 2),
  g('pr-g-23', 3, 'The launch was delayed ', ' a shortage of staff.', ['because', 'due to', 'although', 'despite'], 1),
  g('pr-g-24', 3, "I'd appreciate it if you ", ' me the figures before the meeting.', ['sending', 'to send', 'will send', 'could send'], 3),

  // Grammar · C1 (level 4)
  g('pr-g-25', 4, '', ' had we launched the product than the complaints started.', ['No sooner', 'Hardly', 'Not only', 'Rarely'], 0),
  g('pr-g-26', 4, 'Under no circumstances ', ' share client data with third parties.', ['staff should', 'should staff', 'staff must', 'do staff'], 1),
  g('pr-g-27', 4, 'Had I known about the budget cuts, I ', ' the proposal differently.', ['would write', 'will have written', 'would have written', 'had written'], 2),
  g('pr-g-28', 4, 'The board has yet ', ' a decision on the merger.', ['to reach', 'reaching', 'reach', 'for reaching'], 0),
  g('pr-g-29', 4, 'Given the tight timeline, we cannot afford to ', ' any further delays.', ['raise', 'commit', 'perform', 'incur'], 3),
  g('pr-g-30', 4, 'The proposal was rejected, ', ' was hardly surprising given the cost.', ['that', 'what', 'which', 'it'], 2),

  // Listening · A1 (level 0)
  l(
    'pr-l-01', 0,
    'What time is the meeting?',
    "Hi, it's Karim. The team meeting is at ten thirty today, in room four.",
    ["At ten o'clock", 'At ten thirty', 'At eleven thirty'],
    1,
  ),
  l(
    'pr-l-02', 0,
    'Where is Sara working today?',
    "Hello, this is Sara. I'm not well today, so I'm working from home.",
    ['At home', 'In the office', "At a client's office"],
    0,
  ),
  l(
    'pr-l-03', 0,
    'What does Tom need?',
    "Hi, it's Tom. Can you send me the new price list, please? Thanks.",
    ['A meeting room', 'A phone number', 'The price list'],
    2,
  ),

  // Listening · A2 (level 1)
  l(
    'pr-l-04', 1,
    'Why is Nadia calling?',
    "Hi, it's Nadia from accounts. Your travel form is missing a signature. Can you come to my desk before five o'clock?",
    ['To book a trip', 'To ask for a missing signature', 'To change a meeting time'],
    1,
  ),
  l(
    'pr-l-05', 1,
    'When will the delivery arrive?',
    "Good morning, this is Imran from the warehouse. Your order didn't arrive on Tuesday because of a problem with the van. It will arrive on Thursday morning instead.",
    ['On Tuesday', 'On Wednesday', 'On Thursday'],
    2,
  ),
  l(
    'pr-l-06', 1,
    'What does the manager want the team to do?',
    'Quick update, everyone. The office will be closed on Friday for repairs. Please take your laptops home on Thursday evening.',
    ['Take their laptops home', 'Work late on Friday', 'Come in early on Thursday'],
    0,
  ),

  // Listening · B1 (level 2)
  l(
    'pr-l-07', 2,
    'What is the main problem with the project?',
    "Hi team, here's where we are with the website project. The design is finished and the client is happy with it. But the developers need two more weeks, so we'll miss the launch date of the first of June.",
    ["The client doesn't like the design", 'The launch will be late', 'The developers have left'],
    1,
  ),
  l(
    'pr-l-08', 2,
    'What does Anika want Rafiq to do?',
    "Hi Rafiq, it's Anika. I've just seen the client's email about the contract. I'm in meetings all afternoon, so could you call them and say we'll send the changes by Wednesday? Thanks.",
    ['Call the client', 'Send the contract today', 'Join her meetings'],
    0,
  ),
  l(
    'pr-l-09', 2,
    'How many people should the handouts be printed for?',
    "About Monday's training: we were expecting twenty people, but five have cancelled. Three people from the regional office have joined, though. Please print enough handouts for everyone who's coming.",
    ['Fifteen', 'Twenty', 'Eighteen'],
    2,
  ),

  // Listening · B2 (level 3)
  l(
    'pr-l-10', 3,
    "What is the speaker's opinion of the new schedule?",
    "So, the new schedule. On paper it looks great, and I can see why management likes it. My only concern is that it assumes nobody ever gets ill or goes on leave, which, let's be honest, isn't how things work here.",
    ['She fully supports it', 'She thinks it is unrealistic', "She hasn't read it yet"],
    1,
  ),
  l(
    'pr-l-11', 3,
    'Why is the client unhappy?',
    "Thanks for the update on the order. To be honest, the delay itself isn't the issue; these things happen. What bothers us is that we had to find out from our own customers rather than hearing it from you first.",
    ['The price went up', 'The order was late', 'Nobody told them about the delay'],
    2,
  ),
  l(
    'pr-l-12', 3,
    'What was decided in the meeting?',
    "To sum up today's meeting: we compared both suppliers. Supplier A is cheaper, but their quality has been inconsistent. In the end, we agreed that reliability matters more right now, so we'll stay with Supplier B for another year and review it next spring.",
    ['To stay with the current supplier', 'To switch to the cheaper supplier', 'To delay the decision until spring'],
    0,
  ),

  // Listening · C1 (level 4)
  l(
    'pr-l-13', 4,
    'What is Meera really asking Daniel to do?',
    "Hi Daniel, it's Meera. I've had a look at the draft proposal. There's a lot of good material in there, and I can tell you've put real work in. I just wonder whether the board, who'll have about ten minutes with it, will find their way to the key figures. Have a think and let me know.",
    ['Make the proposal shorter and clearer', 'Add more detailed figures', 'Ask the board for more time'],
    0,
  ),
  l(
    'pr-l-14', 4,
    "What is the speaker's view of the deal?",
    "Look, I'm not going to pretend the numbers are what we hoped for. But we've been chasing this client for three years, and if we walk away now, a competitor will sign them by Friday. I'd rather have a foot in the door at a slightly lower margin than no door at all.",
    ['They should reject it', 'They should accept it despite the low margin', 'They should renegotiate the price'],
    1,
  ),
  l(
    'pr-l-15', 4,
    'What does the speaker suggest about the previous manager?',
    "Welcome to the team, Fatima. You'll find the processes here are, let's say, still being written. Your predecessor had a very personal style of record-keeping, mostly in his head. So the first few weeks may involve a bit of detective work.",
    ['He kept excellent records', 'He still works in the department', 'He left very little documentation'],
    2,
  ),

  // Speaking · A1-A2 (level 1)
  sp('pr-s-01', 1, 'Introduce yourself and describe your job: where you work, what you do and who you work with.'),
  sp('pr-s-02', 1, 'Describe a normal working day, from when you arrive to when you go home.'),

  // Speaking · B1 (level 2)
  sp('pr-s-03', 2, 'Give your team a short update on a task you are working on: what is done, what is left and when it will be finished.'),
  sp('pr-s-04', 2, 'Tell us about a problem you had at work and explain how you solved it.'),

  // Speaking · B2 and up (level 3)
  sp('pr-s-05', 3, "Your manager wants to cut your team's budget by a third: explain why this would be a mistake and suggest an alternative."),
  sp('pr-s-06', 3, 'Describe a time you disagreed with a colleague or a client, and explain how you handled it and what you learnt.'),

  // Writing · B1 (level 2)
  w(
    'pr-w-01', 2,
    'Your meeting with Alex is at 3 PM today, but something came up. Write to Alex and ask to move it to tomorrow.',
    40, 90,
    ['tomorrow', 'meeting', 'sorry', 'time'],
  ),
  w(
    'pr-w-02', 2,
    'Your client, Mr Hasan, has asked when his order will arrive. It is delayed by one week. Write to him, apologise, explain the delay and give the new delivery date.',
    40, 90,
    ['delay', 'order', 'week', 'delivery'],
  ),
]);
