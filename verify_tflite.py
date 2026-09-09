import tensorflow as tf
import numpy as np
from tensorflow.keras.preprocessing import image
import glob

classes = ['coal_soil', 'drought_soil', 'normal_soil', 'sandy_soil', 'soil_insects_soil']

h5 = tf.keras.models.load_model("toprak_verimi/models/soil_analysis_model_final.h5")

interp = tf.lite.Interpreter(model_path="mobile_app/assets/models/soil_model.tflite")
interp.allocate_tensors()
in_d = interp.get_input_details()[0]
out_d = interp.get_output_details()[0]

for path in sorted(glob.glob("toprak_verimi/test_images/*")):
    img = image.load_img(path, target_size=(224, 224))
    arr = image.img_to_array(img)
    batch = np.expand_dims(arr, axis=0)

    h5_pred = h5.predict(batch, verbose=0)[0]

    interp.set_tensor(in_d['index'], batch.astype(np.float32))
    interp.invoke()
    tfl_pred = interp.get_tensor(out_d['index'])[0]

    h5_idx = int(np.argmax(h5_pred))
    tfl_idx = int(np.argmax(tfl_pred))
    print(f"{path}: h5={classes[h5_idx]}({h5_pred[h5_idx]*100:.1f}%) tflite={classes[tfl_idx]}({tfl_pred[tfl_idx]*100:.1f}%) match={h5_idx==tfl_idx}")
