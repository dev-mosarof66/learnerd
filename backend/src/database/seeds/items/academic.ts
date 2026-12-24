import { forMode, g, l, sp, w } from '../item-builders';

export const academicItems = forMode('academic', [
  // Grammar · A1 (level 0)
  g('ac-g-01', 0, 'My class ', " at nine o'clock.", ['start', 'starts', 'starting', 'is start'], 1),
  g('ac-g-02', 0, 'The library is ', ' the second floor.', ['in', 'at', 'on', 'to'], 2),
  g('ac-g-03', 0, 'I ', ' a student at the university.', ['am', 'is', 'are', 'be'], 0),
  g('ac-g-04', 0, 'There ', ' thirty students in our class.', ['is', 'am', 'be', 'are'], 3),
  g('ac-g-05', 0, 'Please open ', ' books to page ten.', ['you', 'your', 'yours', "you're"], 1),
  g('ac-g-06', 0, 'We have a lecture ', ' Monday morning.', ['in', 'at', 'to', 'on'], 3),

  // Grammar · A2 (level 1)
  g('ac-g-07', 1, 'Yesterday I ', ' two hours in the library.', ['spend', 'spent', 'have spent', 'spending'], 1),
  g('ac-g-08', 1, 'The exam was ', ' than I expected.', ['more easy', 'easiest', 'easier', 'most easy'], 2),
  g('ac-g-09', 1, 'You ', ' use your phone during the exam.', ["mustn't", "don't have", "aren't", "haven't"], 0),
  g('ac-g-10', 1, 'I am ', " my assignment right now, so I can't talk.", ['write', 'wrote', 'writes', 'writing'], 3),
  g('ac-g-11', 1, 'Can I borrow this book ', ' two weeks?', ['for', 'since', 'during', 'until'], 0),
  g('ac-g-12', 1, 'Our teacher gave us a lot of ', ' to do over the weekend.', ['homeworks', 'homework', 'a homework', 'homeworking'], 1),

  // Grammar · B1 (level 2)
  g('ac-g-13', 2, 'The results ', ' next week on the department website.', ['will publish', 'will be published', 'are publishing', 'have published'], 1),
  g('ac-g-14', 2, 'If I ', ' more time, I would read the whole book.', ['would have', 'have', 'will have', 'had'], 3),
  g('ac-g-15', 2, 'The professor ', ' taught us statistics has retired.', ['which', 'whose', 'who', 'what'], 2),
  g('ac-g-16', 2, 'We need to ', ' more research before we can reach a conclusion.', ['conduct', 'make', 'take', 'give'], 0),
  g('ac-g-17', 2, 'I have been working on this essay ', ' three days.', ['since', 'for', 'from', 'during'], 1),
  g('ac-g-18', 2, 'The lecture has been cancelled; ', ', the seminar will go ahead as planned.', ['moreover', 'because', 'as a result', 'however'], 3),

  // Grammar · B2 (level 3)
  g('ac-g-19', 3, 'The study ', ' to the conclusion that sleep affects memory.', ['came', 'reached', 'arrived', 'drew'], 0),
  g('ac-g-20', 3, 'If the participants ', ' clearer instructions, the results would have been more reliable.', ['were given', 'had been given', 'would be given', 'have been given'], 1),
  g('ac-g-21', 3, 'Despite ', ' hard all term, he did not pass the final exam.', ['to work', 'he worked', 'worked', 'working'], 3),
  g('ac-g-22', 3, 'The findings of the survey ', ' that most students prefer online materials.', ['suggest', 'suggests', 'suggesting', 'are suggested'], 0),
  g('ac-g-23', 3, 'I wish I ', ' a different topic for my dissertation last year.', ['chose', 'had chosen', 'have chosen', 'would choose'], 1),
  g('ac-g-24', 3, 'This chapter will focus ', ' the causes of urban poverty.', ['about', 'in', 'on', 'at'], 2),

  // Grammar · C1 (level 4)
  g('ac-g-25', 4, 'Had the sample been larger, the results ', ' more conclusive.', ['would have been', 'will be', 'had been', 'would be being'], 0),
  g('ac-g-26', 4, 'Not only ', ' the methodology flawed, but the conclusions were also overstated.', ['it was', 'did', 'was', 'had'], 2),
  g('ac-g-27', 4, 'The evidence ', ' to support the hypothesis, but the sample is too small to be certain.', ['seems that', 'is appearing', 'looks like', 'appears'], 3),
  g('ac-g-28', 4, 'It was not until the final experiment ', ' the researchers noticed the error.', ['when', 'which', 'that', 'what'], 2),
  g('ac-g-29', 4, 'The rapid ', ' of the city has put pressure on public services.', ['expand', 'expansive', 'expanded', 'expansion'], 3),
  g('ac-g-30', 4, 'Before we can ', ' any firm conclusions, we need to analyse the remaining data.', ['take', 'draw', 'pull', 'put'], 1),

  // Listening · A1 (level 0)
  l('ac-l-01', 0, 'What time does the class start today?', "Good morning. Today our English class starts at ten o'clock in room five.", ["At nine o'clock", "At ten o'clock", "At eleven o'clock"], 1),
  l('ac-l-02', 0, 'Where does the teacher want to meet?', 'Hello, everyone. Please meet me in the library after class.', ['In the library', 'In the canteen', 'In the classroom'], 0),
  l('ac-l-03', 0, 'What must students bring tomorrow?', 'Tomorrow we have a test. Please bring a pencil and your student card.', ['A laptop and a dictionary', 'A pen and a notebook', 'A pencil and a student card'], 2),

  // Listening · A2 (level 1)
  l('ac-l-04', 1, 'When is the history essay due?', 'Hi, Rina here. Just a reminder that the history essay is due on Thursday, not Friday. Please hand it in at the department office.', ['On Tuesday', 'On Thursday', 'On Friday'], 1),
  l('ac-l-05', 1, "Why is this afternoon's lecture cancelled?", "I'm sorry, but this afternoon's lecture is cancelled because Doctor Ahmed is ill. We will have it next Monday instead.", ['The lecturer is ill', 'The room is closed', 'The students are on holiday'], 0),
  l('ac-l-06', 1, 'How long can students keep the books?', 'You can borrow up to five books at a time. You can keep them for three weeks, and you can renew them online.', ['Five days', 'One week', 'Three weeks'], 2),

  // Listening · B1 (level 2)
  l('ac-l-07', 2, 'What does the tutor want Arjun to improve?', 'Arjun, your report has some really good ideas, and the structure is clear. However, you need to add more references to support your arguments. Try to use at least five academic sources.', ['His structure', 'His use of sources', 'His grammar'], 1),
  l('ac-l-08', 2, "What is the student's project about?", "For my project, I'm looking at how students in Dhaka travel to university. I'm doing a survey of about two hundred people to find out whether they use buses, rickshaws or the metro.", ['How students travel to university', 'Where students live', 'How much students spend on food'], 0),
  l('ac-l-09', 2, 'What should students do before the seminar?', "For next week's seminar, please read chapter four of the course book. You don't need to write anything, but come ready to discuss the main arguments with your group.", ['Write a summary of chapter four', 'Prepare a short presentation', 'Read a chapter and be ready to discuss it'], 2),

  // Listening · B2 (level 3)
  l('ac-l-10', 3, 'What is the main point of this lecture extract?', 'Many people assume that cities are bad for the environment. In fact, the opposite is often true. Because people in cities live closer together, they tend to use public transport more and need less energy to heat their homes. So, per person, city dwellers can have a smaller carbon footprint than people in the countryside.', ['Cities are worse for the environment than the countryside', 'City dwellers can produce less carbon per person', 'Public transport in cities needs to improve'], 1),
  l('ac-l-11', 3, "What is the lecturer's opinion of online exams?", "Online exams are certainly convenient, and they save the university a lot of money. But I'm not convinced they are fair. It's very hard to stop students from looking things up, and students with poor internet connections are clearly at a disadvantage.", ['She has doubts about whether they are fair', 'She thinks they should replace all other exams', 'She believes they are too expensive'], 0),
  l('ac-l-12', 3, "What can we infer about Priya's draft?", "Priya, I've read your draft. The introduction is excellent, and the literature review is detailed. I'd suggest you spend most of your remaining time on the discussion section, though. At the moment, it mostly repeats your results.", ['It is almost finished', 'It needs a new introduction', 'Its discussion section is weak'], 2),

  // Listening · C1 (level 4)
  l('ac-l-13', 4, "What is the speaker's main argument?", "It's often claimed that social media has made young people less able to concentrate. The evidence for this, however, is surprisingly thin. Most studies rely on self-reported data, and very few follow the same people over time. So while the claim may well turn out to be true, I'd argue that, at present, it's more of an assumption than a finding.", ['Social media clearly damages concentration', 'The claim has not yet been properly supported', 'Young people concentrate better than before'], 1),
  l('ac-l-14', 4, 'Why does the lecturer mention the earlier study?', 'You might remember the study we discussed last week, which found a strong link between diet and exam performance. Well, a larger study published this year failed to find the same effect. This is a good example of why we should be cautious about drawing conclusions from a single piece of research.', ['To show why one study alone is not enough', 'To prove that diet affects exam performance', 'To criticise students for not reading it'], 0),
  l('ac-l-15', 4, "How does the supervisor feel about Farhan's proposal?", "Well, Farhan, it's certainly an ambitious proposal. Interviewing two hundred farmers across six districts would give you a wealth of data. I just wonder whether that's realistic in eight months, given that you'll also need to transcribe and analyse everything. Perhaps we could talk about narrowing the focus a little.", ['She thinks the topic is not interesting', 'She thinks it is too simple', 'She worries it is too large to finish in time'], 2),

  // Speaking · A2 (level 1)
  sp('ac-s-01', 1, 'Tell me about your favourite subject and why you like it.'),
  sp('ac-s-02', 1, 'Describe a typical day at your school, college or university.'),

  // Speaking · B1 (level 2)
  sp('ac-s-03', 2, 'Describe a project or assignment you worked on and what you learned from it.'),
  sp('ac-s-04', 2, 'What do you find most difficult about studying, and how do you deal with it?'),

  // Speaking · B2 (level 3)
  sp('ac-s-05', 3, 'Some people say university education should be free for everyone. Do you agree? Give your reasons.'),
  sp('ac-s-06', 3, 'Do students learn more from lectures or from independent reading? Explain your view with examples.'),

  // Writing · B1 (level 2)
  w('ac-w-01', 2, 'Write an email to your tutor, Dr Hossain. Explain why you cannot finish your essay on time and ask for a one-week extension.', 40, 90, ['extension', 'essay', 'deadline', 'week']),
  w('ac-w-02', 2, 'Write a paragraph giving your opinion: are online classes as useful as classes on campus? Give reasons and an example.', 40, 90, ['online', 'classes', 'campus', 'because', 'example']),
]);
