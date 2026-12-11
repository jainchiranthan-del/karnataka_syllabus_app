import '../data/quiz_data/class9_quiz.dart';
import '../data/quiz_data/class6_quiz.dart';
import '../data/quiz_data/class7_quiz.dart';
import '../data/quiz_data/class8_quiz.dart';
import '../data/quiz_data/class10_quiz.dart';
import '../models/learning_concept.dart';
import '../models/quiz_question.dart';

String _conceptId(String chapter, String concept) =>
    '9|Science|$chapter|$concept';

LearningConcept _mappedConcept(
  QuizQuestion question,
  String chapterId,
  String conceptName,
) {
  return LearningConcept(
    conceptId:
        '${question.classLevel}|${question.subject}|$chapterId|$conceptName',
    grade: '${question.classLevel}th Grade',
    subject: question.subject,
    chapter: question.chapter,
    conceptName: conceptName,
    difficulty: question.difficulty,
  );
}

final Map<String, LearningConcept> _additionalQuestionConcepts = {
  class6Questions[0].id: _mappedConcept(
    class6Questions[0],
    'TheSolarSystem',
    'Planet identification',
  ),
  class6Questions[1].id: _mappedConcept(
    class6Questions[1],
    'Measurement',
    'SI unit of length',
  ),
  class6Questions[2].id: _mappedConcept(
    class6Questions[2],
    'TheLivingOrganisms',
    'Root water absorption',
  ),
  class6Questions[3].id: _mappedConcept(
    class6Questions[3],
    'TheLivingOrganisms',
    'Photosynthesis',
  ),
  class6Questions[4].id: _mappedConcept(
    class6Questions[4],
    'TheLivingOrganisms',
    'Oxygen release in photosynthesis',
  ),
  class6Questions[5].id: _mappedConcept(
    class6Questions[5],
    'TheLivingOrganisms',
    'Living and non-living things',
  ),
  class6Questions[7].id: _mappedConcept(
    class6Questions[7],
    'ElectricityAndCircuits',
    'Electrical conductors',
  ),
  class6Questions[8].id: _mappedConcept(
    class6Questions[8],
    'TemperatureAndWeather',
    'Temperature measurement',
  ),
  class6Questions[9].id: _mappedConcept(
    class6Questions[9],
    'LightShadowsAndReflection',
    'Shadow formation',
  ),
  class7Questions[0].id: _mappedConcept(
    class7Questions[0],
    'PhysicalAndChemicalChanges',
    'Evaporation',
  ),
  class7Questions[1].id: _mappedConcept(
    class7Questions[1],
    'TransportationInAnimalsAndPlants',
    'Heart function',
  ),
  class7Questions[2].id: _mappedConcept(
    class7Questions[2],
    'CellStructureAndFunctions',
    'Nucleus and genetic material',
  ),
  class7Questions[3].id: _mappedConcept(
    class7Questions[3],
    'AcidsBasesAndSalts',
    'Water chemical formula',
  ),
  class7Questions[4].id: _mappedConcept(
    class7Questions[4],
    'MotionAndTime',
    'Velocity as a vector quantity',
  ),
  class7Questions[5].id: _mappedConcept(
    class7Questions[5],
    'TheSolarSystem',
    'Largest planet',
  ),
  class8Questions[0].id: _mappedConcept(
    class8Questions[0],
    'NutritionInAnimals',
    'Largest human gland',
  ),
  class8Questions[1].id: _mappedConcept(
    class8Questions[1],
    'ForceAndPressure',
    'SI unit of force',
  ),
  class8Questions[2].id: _mappedConcept(
    class8Questions[2],
    'Sound',
    'Sound requires a medium',
  ),
  class8Questions[3].id: _mappedConcept(
    class8Questions[3],
    'CropProduction',
    'Carbon dioxide in photosynthesis',
  ),
  class8Questions[4].id: _mappedConcept(
    class8Questions[4],
    'MaterialsMetalsAndNonMetals',
    'Liquid metal at room temperature',
  ),
  class10Questions[0].id: _mappedConcept(
    class10Questions[0],
    'Electricity',
    'SI unit of resistance',
  ),
  class10Questions[1].id: _mappedConcept(
    class10Questions[1],
    'ChemicalReactions',
    'Fermentation',
  ),
  class10Questions[2].id: _mappedConcept(
    class10Questions[2],
    'CellBiology',
    'Cell as basic unit of life',
  ),
  class10Questions[3].id: _mappedConcept(
    class10Questions[3],
    'AirAndAtmosphere',
    'Nitrogen in the atmosphere',
  ),
  class10Questions[4].id: _mappedConcept(
    class10Questions[4],
    'HumanPhysiology',
    'Red blood cell oxygen transport',
  ),
};

final Map<String, LearningConcept> questionConcepts = {
  class9Questions[0].id: LearningConcept(
    conceptId: _conceptId('Electricity', 'SIUnitsOfCurrent'),
    grade: '9th Grade',
    subject: 'Science',
    chapter: 'Electricity',
    conceptName: 'SI units of current',
    difficulty: 'Easy',
  ),
  class9Questions[1].id: LearningConcept(
    conceptId: _conceptId('TransportationInPlants', 'Transpiration'),
    grade: '9th Grade',
    subject: 'Science',
    chapter: 'Transportation in Plants',
    conceptName: 'Transpiration',
    difficulty: 'Medium',
  ),
  class9Questions[2].id: LearningConcept(
    conceptId: _conceptId('StructureOfTheAtom', 'AtomicNumberOfCarbon'),
    grade: '9th Grade',
    subject: 'Science',
    chapter: 'Structure of the Atom',
    conceptName: 'Atomic number of carbon',
    difficulty: 'Medium',
  ),
  class9Questions[3].id: LearningConcept(
    conceptId: _conceptId('AcidsBasesAndSalts', 'NeutralPH'),
    grade: '9th Grade',
    subject: 'Science',
    chapter: 'Acids, Bases and Salts',
    conceptName: 'Neutral pH',
    difficulty: 'Easy',
  ),
  class9Questions[4].id: LearningConcept(
    conceptId: _conceptId('TheHumanEye', 'IrisAndLightControl'),
    grade: '9th Grade',
    subject: 'Science',
    chapter: 'The Human Eye',
    conceptName: 'Iris and light control',
    difficulty: 'Medium',
  ),
  ..._additionalQuestionConcepts,
};

final Map<String, QuestionConceptMetadata> questionConceptRegistry = {
  for (final entry in questionConcepts.entries)
    entry.key: QuestionConceptMetadata(
      questionId: entry.key,
      conceptId: entry.value.conceptId,
      reviewStatus: 'reviewed',
      sourceReference:
          'Existing ${entry.value.grade} ${entry.value.subject} quiz question',
    ),
};

final Map<String, String> legacyConceptIdAliases = {
  '9th grade|science|electricity|si units of current':
      '9|Science|Electricity|SIUnitsOfCurrent',
  '9th grade|science|transportation in plants|transpiration':
      '9|Science|TransportationInPlants|Transpiration',
  '9th grade|science|structure of the atom|atomic number of carbon':
      '9|Science|StructureOfTheAtom|AtomicNumberOfCarbon',
  '9th grade|science|acids, bases and salts|neutral ph':
      '9|Science|AcidsBasesAndSalts|NeutralPH',
  '9th grade|science|the human eye|iris and light control':
      '9|Science|TheHumanEye|IrisAndLightControl',
};

LearningConcept? conceptForQuestion(QuizQuestion question) =>
    questionConcepts[question.id];

// Only distractors with a clear, question-specific role/unit confusion are tagged.
final Map<String, Map<String, String>> questionMisconceptionTags = {
  class9Questions[0].id: {
    'Volt': 'voltage_current_confusion',
    'Ohm': 'resistance_current_confusion',
    'Watt': 'power_current_confusion',
  },
  class9Questions[1].id: {
    'Respiration': 'respiration_transpiration_confusion',
    'Photosynthesis': 'photosynthesis_transpiration_confusion',
  },
  class9Questions[2].id: {'12': 'atomic_number_mass_confusion'},
  class9Questions[3].id: {
    '0': 'neutral_pH_scale_confusion',
    '10': 'neutral_pH_scale_confusion',
    '14': 'neutral_pH_scale_confusion',
  },
  class9Questions[4].id: {
    'Retina': 'eye_structure_function_confusion',
    'Lens': 'eye_structure_function_confusion',
    'Cornea': 'eye_structure_function_confusion',
  },
  class6Questions[0].id: {},
  class6Questions[1].id: {
    'Gram': 'mass_length_unit_confusion',
    'Litre': 'volume_length_unit_confusion',
    'Second': 'time_length_unit_confusion',
  },
  class6Questions[2].id: {
    'Leaves': 'plant_part_function_confusion',
    'Stem': 'plant_part_function_confusion',
    'Flowers': 'plant_part_function_confusion',
  },
  class6Questions[3].id: {
    'Respiration': 'plant_process_confusion',
    'Transpiration': 'plant_process_confusion',
    'Digestion': 'plant_process_confusion',
  },
  class6Questions[4].id: {
    'Carbon dioxide': 'photosynthesis_gas_confusion',
    'Nitrogen': 'photosynthesis_gas_confusion',
    'Hydrogen': 'photosynthesis_gas_confusion',
  },
  class6Questions[5].id: {
    'Bird': 'living_non_living_classification',
    'Mushroom': 'living_non_living_classification',
    'Fish': 'living_non_living_classification',
  },
  class6Questions[7].id: {
    'Wood': 'conductor_insulator_confusion',
    'Plastic': 'conductor_insulator_confusion',
    'Rubber': 'conductor_insulator_confusion',
  },
  class6Questions[8].id: {},
  class6Questions[9].id: {},
  class7Questions[0].id: {
    'Condensation': 'phase_change_direction_confusion',
    'Freezing': 'phase_change_direction_confusion',
    'Melting': 'phase_change_direction_confusion',
  },
  class7Questions[1].id: {
    'Lungs': 'organ_function_confusion',
    'Kidney': 'organ_function_confusion',
    'Stomach': 'organ_function_confusion',
  },
  class7Questions[2].id: {
    'Cytoplasm': 'cell_organelle_function_confusion',
    'Cell wall': 'cell_organelle_function_confusion',
    'Vacuole': 'cell_organelle_function_confusion',
  },
  class7Questions[3].id: {},
  class7Questions[4].id: {
    'Mass': 'scalar_vector_quantity_confusion',
    'Time': 'scalar_vector_quantity_confusion',
    'Speed': 'scalar_vector_quantity_confusion',
  },
  class7Questions[5].id: {},
  class8Questions[0].id: {},
  class8Questions[1].id: {
    'Joule': 'force_unit_confusion',
    'Pascal': 'force_unit_confusion',
    'Watt': 'force_unit_confusion',
  },
  class8Questions[2].id: {},
  class8Questions[3].id: {
    'Oxygen': 'photosynthesis_gas_confusion',
    'Nitrogen': 'photosynthesis_gas_confusion',
    'Hydrogen': 'photosynthesis_gas_confusion',
  },
  class8Questions[4].id: {},
  class10Questions[0].id: {
    'Volt': 'resistance_unit_confusion',
    'Ampere': 'resistance_unit_confusion',
    'Watt': 'resistance_unit_confusion',
  },
  class10Questions[1].id: {
    'Distillation': 'sugar_alcohol_process_confusion',
    'Condensation': 'sugar_alcohol_process_confusion',
    'Hydrolysis': 'sugar_alcohol_process_confusion',
  },
  class10Questions[2].id: {
    'Atom': 'life_unit_hierarchy_confusion',
    'Molecule': 'life_unit_hierarchy_confusion',
    'Tissue': 'life_unit_hierarchy_confusion',
  },
  class10Questions[3].id: {
    'Oxygen': 'atmosphere_abundance_confusion',
    'Carbon dioxide': 'atmosphere_abundance_confusion',
    'Hydrogen': 'atmosphere_abundance_confusion',
  },
  class10Questions[4].id: {
    'Digest food': 'blood_cell_function_confusion',
    'Fight infection': 'blood_cell_function_confusion',
    'Filter blood': 'blood_cell_function_confusion',
  },
};

String? misconceptionTagFor(String questionId, String selectedAnswer) =>
    questionMisconceptionTags[questionId]?[selectedAnswer];
