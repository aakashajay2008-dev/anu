-- Clean up sample topic if present
DELETE FROM flashcards WHERE lesson_id IN (SELECT id FROM lessons WHERE is_sample = true);
DELETE FROM lesson_sections WHERE lesson_id IN (SELECT id FROM lessons WHERE is_sample = true);
DELETE FROM lessons WHERE is_sample = true;
DELETE FROM questions WHERE is_sample = true;
DELETE FROM syllabus_nodes WHERE code = 'SAMPLE.1';

-- 1. Insert remaining official Paper 1 & Paper 2 Units
INSERT INTO syllabus_nodes (code, title, paper, parent_id, sort_order) VALUES
  ('P1.U3', 'Unit 3: Comprehension', 'paper1', NULL, 30),
  ('P1.U5', 'Unit 5: Mathematical Reasoning and Aptitude', 'paper1', NULL, 50),
  ('P1.U7', 'Unit 7: Data Interpretation', 'paper1', NULL, 70),
  ('P2.U4', 'Unit 4: Non-Fictional Prose', 'paper2_english', NULL, 40),
  ('P2.U5', 'Unit 5: Language: Basic Concepts, Theories and Pedagogy (English in Use)', 'paper2_english', NULL, 50),
  ('P2.U6', 'Unit 6: English in India: History, Evolution and Futures', 'paper2_english', NULL, 60),
  ('P2.U10', 'Unit 10: Research Methods and Materials in English', 'paper2_english', NULL, 100)
ON CONFLICT (code) DO UPDATE SET title = EXCLUDED.title, sort_order = EXCLUDED.sort_order;

-- 2. Insert high-yield subtopics for syllabus navigation
INSERT INTO syllabus_nodes (code, title, paper, parent_id, sort_order) VALUES
  ('P1.U6.NYAYA', 'Indian Logic: Means of Knowledge (Pramanas) and Hetvabhasa (Fallacies)', 'paper1', (SELECT id FROM syllabus_nodes WHERE code = 'P1.U6'), 10),
  ('P1.U2.METHODS', 'Research Methods, Sampling, Positivism vs Post-Positivism', 'paper1', (SELECT id FROM syllabus_nodes WHERE code = 'P1.U2'), 10),
  ('P1.U8.DIGITAL', 'Digital Initiatives in Higher Education (SWAYAM, Swayam Prabha, Digilocker)', 'paper1', (SELECT id FROM syllabus_nodes WHERE code = 'P1.U8'), 10),
  ('P2.U7.POSTCOL', 'Postcolonial Theory: Said, Bhabha, Spivak and Fanon', 'paper2_english', (SELECT id FROM syllabus_nodes WHERE code = 'P2.U7'), 10),
  ('P2.U8.CRITICISM', 'Classical to Modern Literary Criticism: Aristotle to New Criticism', 'paper2_english', (SELECT id FROM syllabus_nodes WHERE code = 'P2.U8'), 10),
  ('P2.U9.THEORY', 'Post-WWII Theory: Structuralism, Post-Structuralism, Psychoanalysis, Ecocriticism', 'paper2_english', (SELECT id FROM syllabus_nodes WHERE code = 'P2.U9'), 10)
ON CONFLICT (code) DO UPDATE SET title = EXCLUDED.title, parent_id = EXCLUDED.parent_id;

-- 3. Insert Extra Detailed Lessons with Sections and Flashcards

-- Lesson 1: Homi Bhabha
INSERT INTO lessons (id, syllabus_node_id, slug, title, summary, status, is_published, is_sample, last_verified_on)
VALUES (
  'e1111111-1111-4111-8111-111111111111',
  (SELECT id FROM syllabus_nodes WHERE code = 'P2.U7'),
  'homi-bhabha-hybridity-mimicry-third-space',
  'Homi K. Bhabha: The Location of Culture, Mimicry, Hybridity, and Third Space',
  'Comprehensive analysis of Homi K. Bhabha’s key postcolonial essays in The Location of Culture (1994), focusing on concepts frequently tested in UGC NET English.',
  'published',
  true,
  false,
  CURRENT_DATE
)
ON CONFLICT (slug) DO UPDATE SET
  title = EXCLUDED.title,
  summary = EXCLUDED.summary,
  is_published = true;

INSERT INTO lesson_sections (lesson_id, sort_order, heading, body_markdown) VALUES
  ('e1111111-1111-4111-8111-111111111111', 1, 'Core Texts and Intellectual Background', 'Homi K. Bhabha (born 1949) is a leading postcolonial theorist alongside Edward Said and Gayatri Chakravorty Spivak (often grouped as the "Holy Trinity" of postcolonialism).\n\nKey published works:\n- **"Nation and Narration" (1990, edited)**\n- **"The Location of Culture" (1994)**\n- Notable individual essays: *"Of Mimicry and Man: The Ambivalence of Colonial Discourse"*, *"The Commitment to Theory"*, *"Signs Taken for Wonders"*, and *"DissemiNation: Time, narrative and the margins of the modern nation"*.'),
  ('e1111111-1111-4111-8111-111111111111', 2, 'Colonial Mimicry and Ambivalence', 'In *"Of Mimicry and Man"*, Bhabha asserts that colonial discourse encourages the colonized subject to "mimic" the colonizer: to adopt British language, attire, religion, and manners.\n\nHowever, this mimicry is always ambivalently constructed:\n> *"Colonial mimicry is the desire for a reformed, recognizable Other, as a subject of a difference that is almost the same, but not quite."*\n\nBecause the mimic subject is *"almost the same, but not white"*, mimicry becomes a site of double vision, irony, and menace to colonial authority rather than obedient replication.'),
  ('e1111111-1111-4111-8111-111111111111', 3, 'Hybridity and the Third Space of Enunciation', 'Bhabha rejects the notion of pristine, unadulterated "cultural purity". Instead:\n\n1. **Hybridity**: Rather than a static fusion, hybridity describes the dynamic, disruptive space where cultural differences encounter one another and subvert the colonizer’s claim to singular origin and authority.\n2. **Third Space of Enunciation**: In *"The Commitment to Theory"*, Bhabha posits an ambivalent, interstitial space between two contradictory cultural systems where meaning is negotiated. The Third Space makes all claims to hierarchical cultural purity impossible.\n3. **Pedagogical vs. Performative**: In *"DissemiNation"*, Bhabha contrasts the **pedagogical** (the state’s fixed, historical narrative of the "people") with the **performative** (the living, heterogeneous practices of minorities and migrants in daily life that continuously rewrite the nation).')
ON CONFLICT DO NOTHING;

INSERT INTO flashcards (lesson_id, front, back, sort_order) VALUES
  ('e1111111-1111-4111-8111-111111111111', 'Define Homi Bhabha’s famous phrase characterizing colonial mimicry.', '"Almost the same, but not quite" (or "almost the same, but not white"). It represents the ambivalence of colonial discourse.', 1),
  ('e1111111-1111-4111-8111-111111111111', 'What is the "Third Space of Enunciation"?', 'An interstitial, ambivalent space where cultural identities and meanings are negotiated, destroying claims to cultural purity or hierarchy.', 2),
  ('e1111111-1111-4111-8111-111111111111', 'Distinguish between "pedagogical" and "performative" time in Bhabha’s "DissemiNation".', 'Pedagogical time is the totalizing, historical narrative of the nation as a continuous whole; performative time is the disruptive, day-to-day living reality of minorities and migrants that fractures that totalizing narrative.', 3)
ON CONFLICT DO NOTHING;

-- Lesson 2: ICT in Higher Education
INSERT INTO lessons (id, syllabus_node_id, slug, title, summary, status, is_published, is_sample, last_verified_on)
VALUES (
  'e2222222-2222-4222-8222-222222222222',
  (SELECT id FROM syllabus_nodes WHERE code = 'P1.U8'),
  'digital-initiatives-higher-education-swayam-ict',
  'Digital Initiatives in Higher Education: SWAYAM, Swayam Prabha, Digilocker & NAD',
  'Comprehensive breakdown of government ICT educational platforms under the Ministry of Education tested in Paper 1.',
  'published',
  true,
  false,
  CURRENT_DATE
)
ON CONFLICT (slug) DO UPDATE SET
  title = EXCLUDED.title,
  summary = EXCLUDED.summary,
  is_published = true;

INSERT INTO lesson_sections (lesson_id, sort_order, heading, body_markdown) VALUES
  ('e2222222-2222-4222-8222-222222222222', 1, 'SWAYAM & Swayam Prabha', '1. **SWAYAM (Study Webs of Active-Learning for Young Aspiring Minds)**:\n- Indigenously developed platform designed to achieve three cardinal principles of Education Policy: **Access, Equity, and Quality**.\n- Hosts courses from Class 9 up to Post-Graduation across 4 Quadrants: (1) Video lectures, (2) Reading material, (3) Self-assessment tests/quizzes, (4) Online discussion forum.\n- Nine National Coordinators: AICTE, NPTEL, UGC, CEC, NCERT, NIOS, IGNOU, IIMB, NITTTR.\n\n2. **Swayam Prabha**:\n- A group of 40 DTH (Direct-To-Home) channels broadcasting educational programmes 24x7 using the **GSAT-15 satellite**.\n- Uplinked from BISAG-N (Gandhinagar, Gujarat).\n- New content broadcast for at least 4 hours every day, repeated 5 times a day to suit learner convenience.'),
  ('e2222222-2222-4222-8222-222222222222', 2, 'NAD, Digilocker & Academic Bank of Credits (ABC)', '1. **National Academic Depository (NAD)**: A 24x7 online storehouse of all academic awards (degrees, diplomas, mark sheets) digitally logged by academic institutions.\n2. **Academic Bank of Credits (ABC)**: Under NEP 2020, allows student mobility by digitally depositing, transferring, and redeeming credits earned from recognized Higher Educational Institutions.\n3. **National Digital Library of India (NDLI)**: Developed by IIT Kharagpur, a digital repository of learning resources for all academic levels.'),
  ('e2222222-2222-4222-8222-222222222222', 3, 'Key Technical Terminology for Paper 1', '- **Synchronous vs Asynchronous Communication**: Synchronous occurs in real-time (live video conference, chat); Asynchronous occurs with time delay (email, discussion boards, recorded MOOC videos).\n- **Computer Memory Hierarchy**: Registers > Cache (L1, L2, L3) > Primary RAM/ROM > SSD > HDD > Optical Disk > Magnetic Tape.\n- **IPv4 vs IPv6**: IPv4 uses 32-bit addresses; IPv6 uses 128-bit addresses.')
ON CONFLICT DO NOTHING;

INSERT INTO flashcards (lesson_id, front, back, sort_order) VALUES
  ('e2222222-2222-4222-8222-222222222222', 'What are the 4 quadrants of a SWAYAM course?', '1. e-Tutorial (Video/Audio), 2. e-Content (Reading text/PDF), 3. Assessment (Quizzes/Tests), 4. Discussion Forum (Doubt clarification).', 1),
  ('e2222222-2222-4222-8222-222222222222', 'Which satellite is utilized for Swayam Prabha DTH channels?', 'GSAT-15 satellite.', 2),
  ('e2222222-2222-4222-8222-222222222222', 'What is the role of the Academic Bank of Credits (ABC) under NEP 2020?', 'To store and transfer student course credits digitally, enabling multiple entry and exit points in higher education.', 3)
ON CONFLICT DO NOTHING;

-- 4. Insert 15 High-Yield UGC NET Practice Quiz Questions
INSERT INTO questions (
  id, syllabus_node_id, paper, question_text, question_type,
  difficulty, explanation, source_tag, is_published, is_sample
) VALUES
  -- Q1: Paper 2 English (Theory)
  ('f1111111-1111-4111-8111-000000000001', (SELECT id FROM syllabus_nodes WHERE code = 'P2.U9'), 'paper2_english',
   'Who coined the term "defamiliarization" (ostranenie) in Russian Formalism?',
   'single_choice', 'easy',
   'Viktor Shklovsky coined "defamiliarization" (ostranenie) in his seminal 1917 essay "Art as Technique" (or "Art as Device"). He argued that art exists that one may recover the sensation of life; to make stone stony.',
   'UGC NET PYQ', true, false),

  -- Q2: Paper 2 English (Criticism)
  ('f1111111-1111-4111-8111-000000000002', (SELECT id FROM syllabus_nodes WHERE code = 'P2.U8'), 'paper2_english',
   'In Aristotle’s "Poetics", which of the following is considered the most important among the six formative elements of tragedy?',
   'single_choice', 'easy',
   'Aristotle declared Plot (Mythos) as the "first principle" and "the soul of a tragedy", ranking it above Character (Ethos), Thought (Dianoia), Diction (Lexis), Melody (Melos), and Spectacle (Opsis).',
   'UGC NET PYQ', true, false),

  -- Q3: Paper 2 English (Postcolonial)
  ('f1111111-1111-4111-8111-000000000003', (SELECT id FROM syllabus_nodes WHERE code = 'P2.U7'), 'paper2_english',
   'In which 1988 essay did Gayatri Chakravorty Spivak analyze the suicide of Bhuvaneswari Bhaduri to explore subaltern representation?',
   'single_choice', 'medium',
   'Spivak analyzed Bhuvaneswari Bhaduri’s death in her landmark essay "Can the Subaltern Speak?" (1988), concluding that the subaltern woman as subject cannot be heard within dominant imperialist and patriarchal discourses.',
   'UGC NET PYQ', true, false),

  -- Q4: Paper 2 English (Drama)
  ('f1111111-1111-4111-8111-000000000004', (SELECT id FROM syllabus_nodes WHERE code = 'P2.U1'), 'paper2_english',
   'Which concept did Bertolt Brecht introduce in Epic Theatre to prevent the audience from passive emotional absorption?',
   'single_choice', 'medium',
   'Bertolt Brecht developed the "Verfremdungseffekt" (Alienation Effect or Distancing Effect) in Epic Theatre to encourage critical reflection rather than emotional catharsis.',
   'UGC NET PYQ', true, false),

  -- Q5: Paper 2 English (Poetry)
  ('f1111111-1111-4111-8111-000000000005', (SELECT id FROM syllabus_nodes WHERE code = 'P2.U2'), 'paper2_english',
   'The opening line "April is the cruellest month, breeding / Lilacs out of the dead land" begins which section of T. S. Eliot’s "The Waste Land"?',
   'single_choice', 'easy',
   'The line opens Section I: "The Burial of the Dead". The 5 sections in sequence are: 1. The Burial of the Dead, 2. A Game of Chess, 3. The Fire Sermon, 4. Death by Water, 5. What the Thunder Said.',
   'UGC NET PYQ', true, false),

  -- Q6: Paper 1 (Research Aptitude)
  ('f1111111-1111-4111-8111-000000000006', (SELECT id FROM syllabus_nodes WHERE code = 'P1.U2'), 'paper1',
   'A researcher commits a Type I Error (Alpha Error) when:',
   'single_choice', 'medium',
   'A Type I Error occurs when a TRUE null hypothesis (H0) is rejected. A Type II Error occurs when a FALSE null hypothesis is accepted/failed to be rejected.',
   'UGC NET PYQ', true, false),

  -- Q7: Paper 1 (Teaching Aptitude)
  ('f1111111-1111-4111-8111-000000000007', (SELECT id FROM syllabus_nodes WHERE code = 'P1.U1'), 'paper1',
   'Which evaluation method is conducted periodically during the instructional process to provide continuous feedback to both teacher and student?',
   'single_choice', 'easy',
   'Formative evaluation takes place during the process of instruction (e.g. weekly quizzes, classroom questions) to guide learning. Summative evaluation occurs at the end of a course to certify achievement.',
   'UGC NET PYQ', true, false),

  -- Q8: Paper 1 (Logical Reasoning)
  ('f1111111-1111-4111-8111-000000000008', (SELECT id FROM syllabus_nodes WHERE code = 'P1.U6'), 'paper1',
   'In Classical Indian Logic (Nyaya), the proposition "The hill has fire because it has smoke" is an example of which step in the five-member syllogism (Pancha-Avayava)?',
   'single_choice', 'medium',
   'The 5 members are: 1. Pratijna (Proposition: The hill has fire), 2. Hetu (Reason: Because it has smoke), 3. Udaharana (Example: Wherever there is smoke there is fire, as in a kitchen), 4. Upanaya (Application), 5. Nigamana (Conclusion).',
   'UGC NET PYQ', true, false),

  -- Q9: Paper 1 (People and Environment)
  ('f1111111-1111-4111-8111-000000000009', (SELECT id FROM syllabus_nodes WHERE code = 'P1.U9'), 'paper1',
   'Under the United Nations 2030 Agenda, how many Sustainable Development Goals (SDGs) and associated targets were established?',
   'single_choice', 'easy',
   'The 2030 Agenda for Sustainable Development adopted by all UN Member States in 2015 includes 17 Sustainable Development Goals (SDGs) and 169 specific targets.',
   'UGC NET PYQ', true, false),

  -- Q10: Paper 1 (Higher Education)
  ('f1111111-1111-4111-8111-000000000010', (SELECT id FROM syllabus_nodes WHERE code = 'P1.U10'), 'paper1',
   'The National Education Policy (NEP) 2020 proposes replacing the 10+2 school structure with which curricular framework?',
   'single_choice', 'easy',
   'NEP 2020 replaces the 10+2 structure with a 5+3+3+4 structure corresponding to ages 3-8 (Foundational), 8-11 (Preparatory), 11-14 (Middle), and 14-18 (Secondary).',
   'UGC NET PYQ', true, false),

  -- Q11: Paper 1 (ICT)
  ('f1111111-1111-4111-8111-000000000011', (SELECT id FROM syllabus_nodes WHERE code = 'P1.U8'), 'paper1',
   'Which among the following memory types is volatile and placed directly between the CPU and main memory to accelerate data access?',
   'single_choice', 'easy',
   'Cache memory is high-speed volatile semiconductor memory that sits directly between the CPU and RAM to store frequently accessed data and instructions.',
   'UGC NET PYQ', true, false),

  -- Q12: Paper 2 English (Fiction)
  ('f1111111-1111-4111-8111-000000000012', (SELECT id FROM syllabus_nodes WHERE code = 'P2.U3'), 'paper2_english',
   'Who coined the term "Stream of Consciousness" in his 1890 work "The Principles of Psychology"?',
   'single_choice', 'medium',
   'William James coined "stream of consciousness" in "The Principles of Psychology" (1890) to describe the uninterrupted flow of mental experience, later famously adopted as a narrative technique by James Joyce and Virginia Woolf.',
   'UGC NET PYQ', true, false),

  -- Q13: Paper 2 English (Theory)
  ('f1111111-1111-4111-8111-000000000013', (SELECT id FROM syllabus_nodes WHERE code = 'P2.U9'), 'paper2_english',
   'In "The Death of the Author" (1967), Roland Barthes asserts that the birth of the reader must be at the cost of:',
   'single_choice', 'easy',
   'Roland Barthes famously concludes: "The birth of the reader must be ransomed by the death of the Author." He asserts that meaning is generated by language and the reader, not by the biographical intentions of the author.',
   'UGC NET PYQ', true, false),

  -- Q14: Paper 1 (Communication)
  ('f1111111-1111-4111-8111-000000000014', (SELECT id FROM syllabus_nodes WHERE code = 'P1.U4'), 'paper1',
   'When communication flows from a subordinate to a superior in an organizational hierarchy, it is termed:',
   'single_choice', 'easy',
   'Upward communication flows from lower levels (subordinates) to higher levels (managers/supervisors), typically taking the form of feedback, reports, or grievances.',
   'UGC NET PYQ', true, false),

  -- Q15: Paper 2 English (Linguistics / Language)
  ('f1111111-1111-4111-8111-000000000015', (SELECT id FROM syllabus_nodes WHERE code = 'P2.U5'), 'paper2_english',
   'According to Ferdinand de Saussure, a linguistic sign is composed of which two indivisible components?',
   'single_choice', 'easy',
   'Saussure defined the sign as a dyadic union of the "Signifier" (sound-image / word form) and the "Signified" (mental concept), linked arbitrarily.',
   'UGC NET PYQ', true, false)
ON CONFLICT (id) DO UPDATE SET
  question_text = EXCLUDED.question_text,
  explanation = EXCLUDED.explanation,
  is_published = true;

-- 5. Insert Options for the Questions
INSERT INTO question_options (question_id, option_letter, option_text, is_correct, sort_order) VALUES
  -- Q1 (Defamiliarization)
  ('f1111111-1111-4111-8111-000000000001', 'A', 'Mikhail Bakhtin', false, 1),
  ('f1111111-1111-4111-8111-000000000001', 'B', 'Viktor Shklovsky', true, 2),
  ('f1111111-1111-4111-8111-000000000001', 'C', 'Roman Jakobson', false, 3),
  ('f1111111-1111-4111-8111-000000000001', 'D', 'Vladimir Propp', false, 4),

  -- Q2 (Poetics 6 elements)
  ('f1111111-1111-4111-8111-000000000002', 'A', 'Character (Ethos)', false, 1),
  ('f1111111-1111-4111-8111-000000000002', 'B', 'Diction (Lexis)', false, 2),
  ('f1111111-1111-4111-8111-000000000002', 'C', 'Plot (Mythos)', true, 3),
  ('f1111111-1111-4111-8111-000000000002', 'D', 'Spectacle (Opsis)', false, 4),

  -- Q3 (Spivak)
  ('f1111111-1111-4111-8111-000000000003', 'A', 'Three Women’s Texts and a Critique of Imperialism', false, 1),
  ('f1111111-1111-4111-8111-000000000003', 'B', 'Can the Subaltern Speak?', true, 2),
  ('f1111111-1111-4111-8111-000000000003', 'C', 'The Post-Colonial Critic', false, 3),
  ('f1111111-1111-4111-8111-000000000003', 'D', 'A Critique of Postcolonial Reason', false, 4),

  -- Q4 (Brecht)
  ('f1111111-1111-4111-8111-000000000004', 'A', 'Catharsis', false, 1),
  ('f1111111-1111-4111-8111-000000000004', 'B', 'Alienation Effect (Verfremdungseffekt)', true, 2),
  ('f1111111-1111-4111-8111-000000000004', 'C', 'Method Acting', false, 3),
  ('f1111111-1111-4111-8111-000000000004', 'D', 'Hamartia', false, 4),

  -- Q5 (Waste Land)
  ('f1111111-1111-4111-8111-000000000005', 'A', 'A Game of Chess', false, 1),
  ('f1111111-1111-4111-8111-000000000005', 'B', 'The Burial of the Dead', true, 2),
  ('f1111111-1111-4111-8111-000000000005', 'C', 'The Fire Sermon', false, 3),
  ('f1111111-1111-4111-8111-000000000005', 'D', 'Death by Water', false, 4),

  -- Q6 (Type I Error)
  ('f1111111-1111-4111-8111-000000000006', 'A', 'Rejecting a TRUE Null Hypothesis', true, 1),
  ('f1111111-1111-4111-8111-000000000006', 'B', 'Accepting a FALSE Null Hypothesis', false, 2),
  ('f1111111-1111-4111-8111-000000000006', 'C', 'Rejecting an Alternative Hypothesis', false, 3),
  ('f1111111-1111-4111-8111-000000000006', 'D', 'Selecting a biased sample', false, 4),

  -- Q7 (Formative Evaluation)
  ('f1111111-1111-4111-8111-000000000007', 'A', 'Summative Evaluation', false, 1),
  ('f1111111-1111-4111-8111-000000000007', 'B', 'Formative Evaluation', true, 2),
  ('f1111111-1111-4111-8111-000000000007', 'C', 'Placement Evaluation', false, 3),
  ('f1111111-1111-4111-8111-000000000007', 'D', 'Norm-Referenced Evaluation', false, 4),

  -- Q8 (Nyaya Hetu)
  ('f1111111-1111-4111-8111-000000000008', 'A', 'Pratijna (Proposition)', false, 1),
  ('f1111111-1111-4111-8111-000000000008', 'B', 'Hetu (Reason)', true, 2),
  ('f1111111-1111-4111-8111-000000000008', 'C', 'Udaharana (Example)', false, 3),
  ('f1111111-1111-4111-8111-000000000008', 'D', 'Nigamana (Conclusion)', false, 4),

  -- Q9 (SDGs)
  ('f1111111-1111-4111-8111-000000000009', 'A', '8 Goals and 18 Targets', false, 1),
  ('f1111111-1111-4111-8111-000000000009', 'B', '15 Goals and 150 Targets', false, 2),
  ('f1111111-1111-4111-8111-000000000009', 'C', '17 Goals and 169 Targets', true, 3),
  ('f1111111-1111-4111-8111-000000000009', 'D', '21 Goals and 200 Targets', false, 4),

  -- Q10 (NEP 2020)
  ('f1111111-1111-4111-8111-000000000010', 'A', '5 + 3 + 3 + 4', true, 1),
  ('f1111111-1111-4111-8111-000000000010', 'B', '3 + 4 + 4 + 5', false, 2),
  ('f1111111-1111-4111-8111-000000000010', 'C', '5 + 4 + 3 + 2', false, 3),
  ('f1111111-1111-4111-8111-000000000010', 'D', '4 + 4 + 3 + 3', false, 4),

  -- Q11 (Cache Memory)
  ('f1111111-1111-4111-8111-000000000011', 'A', 'ROM', false, 1),
  ('f1111111-1111-4111-8111-000000000011', 'B', 'Cache Memory', true, 2),
  ('f1111111-1111-4111-8111-000000000011', 'C', 'Hard Disk Drive', false, 3),
  ('f1111111-1111-4111-8111-000000000011', 'D', 'Flash Thumb Drive', false, 4),

  -- Q12 (William James Stream of Consciousness)
  ('f1111111-1111-4111-8111-000000000012', 'A', 'Sigmund Freud', false, 1),
  ('f1111111-1111-4111-8111-000000000012', 'B', 'William James', true, 2),
  ('f1111111-1111-4111-8111-000000000012', 'C', 'Virginia Woolf', false, 3),
  ('f1111111-1111-4111-8111-000000000012', 'D', 'Dorothy Richardson', false, 4),

  -- Q13 (Death of the Author)
  ('f1111111-1111-4111-8111-000000000013', 'A', 'The death of the Author', true, 1),
  ('f1111111-1111-4111-8111-000000000013', 'B', 'The birth of the Critic', false, 2),
  ('f1111111-1111-4111-8111-000000000013', 'C', 'The death of Language', false, 3),
  ('f1111111-1111-4111-8111-000000000013', 'D', 'The rise of Formalism', false, 4),

  -- Q14 (Upward communication)
  ('f1111111-1111-4111-8111-000000000014', 'A', 'Downward communication', false, 1),
  ('f1111111-1111-4111-8111-000000000014', 'B', 'Upward communication', true, 2),
  ('f1111111-1111-4111-8111-000000000014', 'C', 'Lateral/Horizontal communication', false, 3),
  ('f1111111-1111-4111-8111-000000000014', 'D', 'Grapevine communication', false, 4),

  -- Q15 (Signifier and Signified)
  ('f1111111-1111-4111-8111-000000000015', 'A', 'Langue and Parole', false, 1),
  ('f1111111-1111-4111-8111-000000000015', 'B', 'Signifier and Signified', true, 2),
  ('f1111111-1111-4111-8111-000000000015', 'C', 'Syntagm and Paradigm', false, 3),
  ('f1111111-1111-4111-8111-000000000015', 'D', 'Competence and Performance', false, 4)
ON CONFLICT DO NOTHING;
