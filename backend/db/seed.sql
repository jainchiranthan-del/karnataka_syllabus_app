INSERT INTO grades (id, display_name) VALUES (9, '9th Grade') ON CONFLICT DO NOTHING;
INSERT INTO subjects (id, grade_id, display_name) VALUES ('9-science', 9, 'Science') ON CONFLICT DO NOTHING;

INSERT INTO chapters (id, subject_id, display_name) VALUES
  ('Electricity', '9-science', 'Electricity'),
  ('TransportationInPlants', '9-science', 'Transportation in Plants'),
  ('StructureOfTheAtom', '9-science', 'Structure of the Atom'),
  ('AcidsBasesAndSalts', '9-science', 'Acids, Bases and Salts'),
  ('TheHumanEye', '9-science', 'The Human Eye')
ON CONFLICT DO NOTHING;

INSERT INTO concepts (concept_id, grade_id, subject_id, chapter_id, display_name, difficulty, review_status, source_reference) VALUES
  ('9|Science|Electricity|SIUnitsOfCurrent', 9, '9-science', 'Electricity', 'SI units of current', 'Easy', 'reviewed', 'Existing class9_quiz.dart question'),
  ('9|Science|TransportationInPlants|Transpiration', 9, '9-science', 'TransportationInPlants', 'Transpiration', 'Medium', 'reviewed', 'Existing class9_quiz.dart question'),
  ('9|Science|StructureOfTheAtom|AtomicNumberOfCarbon', 9, '9-science', 'StructureOfTheAtom', 'Atomic number of carbon', 'Medium', 'reviewed', 'Existing class9_quiz.dart question'),
  ('9|Science|AcidsBasesAndSalts|NeutralPH', 9, '9-science', 'AcidsBasesAndSalts', 'Neutral pH', 'Easy', 'reviewed', 'Existing class9_quiz.dart question'),
  ('9|Science|TheHumanEye|IrisAndLightControl', 9, '9-science', 'TheHumanEye', 'Iris and light control', 'Medium', 'reviewed', 'Existing class9_quiz.dart question')
ON CONFLICT DO NOTHING;

INSERT INTO questions (question_id, concept_id, question_text, options, correct_answer, difficulty, source_reference) VALUES
  ('9-science-q1', '9|Science|Electricity|SIUnitsOfCurrent', 'The SI unit of electric current is:', '["Volt", "Ohm", "Ampere", "Watt"]'::jsonb, 'Ampere', 'Easy', 'Existing class9_quiz.dart'),
  ('9-science-q2', '9|Science|TransportationInPlants|Transpiration', 'The process by which plants lose water vapor is called:', '["Respiration", "Transpiration", "Photosynthesis", "Digestion"]'::jsonb, 'Transpiration', 'Medium', 'Existing class9_quiz.dart'),
  ('9-science-q3', '9|Science|StructureOfTheAtom|AtomicNumberOfCarbon', 'The atomic number of carbon is:', '["4", "6", "8", "12"]'::jsonb, '6', 'Medium', 'Existing class9_quiz.dart'),
  ('9-science-q4', '9|Science|AcidsBasesAndSalts|NeutralPH', 'The pH value of a neutral solution is:', '["0", "7", "10", "14"]'::jsonb, '7', 'Easy', 'Existing class9_quiz.dart'),
  ('9-science-q5', '9|Science|TheHumanEye|IrisAndLightControl', 'Which part of the eye controls the amount of light entering?', '["Retina", "Lens", "Iris", "Cornea"]'::jsonb, 'Iris', 'Medium', 'Existing class9_quiz.dart')
ON CONFLICT DO NOTHING;

INSERT INTO learning_resources (resource_id, concept_id, resource_type, title, uri) VALUES
  ('9-science-pdf-electricity', '9|Science|Electricity|SIUnitsOfCurrent', 'pdf', 'Class 9 Science electricity source', 'assets/pdfs/kseeb-Class-9-science.pdf'),
  ('9-science-pdf-plants', '9|Science|TransportationInPlants|Transpiration', 'pdf', 'Class 9 Science plants source', 'assets/pdfs/kseeb-Class-9-science.pdf'),
  ('9-science-pdf-atom', '9|Science|StructureOfTheAtom|AtomicNumberOfCarbon', 'pdf', 'Class 9 Science atom source', 'assets/pdfs/kseeb-Class-9-science.pdf'),
  ('9-science-pdf-acids', '9|Science|AcidsBasesAndSalts|NeutralPH', 'pdf', 'Class 9 Science acids source', 'assets/pdfs/kseeb-Class-9-science.pdf'),
  ('9-science-pdf-eye', '9|Science|TheHumanEye|IrisAndLightControl', 'pdf', 'Class 9 Science eye source', 'assets/pdfs/kseeb-Class-9-science.pdf')
ON CONFLICT DO NOTHING;
