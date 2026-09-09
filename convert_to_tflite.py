import tensorflow as tf
import numpy as np

MODEL_PATH = "toprak_verimi/models/soil_analysis_model_final.h5"
OUT_PATH = "mobile_app/assets/models/soil_model.tflite"

model = tf.keras.models.load_model(MODEL_PATH)
model.summary()

print("Input shape:", model.input_shape)
print("Output shape:", model.output_shape)

converter = tf.lite.TFLiteConverter.from_keras_model(model)
converter.optimizations = [tf.lite.Optimize.DEFAULT]
converter.target_spec.supported_types = [tf.float16]
tflite_model = converter.convert()

with open(OUT_PATH, "wb") as f:
    f.write(tflite_model)
print(f"Saved: {OUT_PATH} ({len(tflite_model)/1024:.1f} KB)")

# Sanity check inference with the raw h5 model vs tflite on a random image-like input
interpreter = tf.lite.Interpreter(model_path=OUT_PATH)
interpreter.allocate_tensors()
in_details = interpreter.get_input_tensor_details() if hasattr(interpreter, 'get_input_tensor_details') else interpreter.get_input_details()
print("TFLite input details:", interpreter.get_input_details())
print("TFLite output details:", interpreter.get_output_details())
