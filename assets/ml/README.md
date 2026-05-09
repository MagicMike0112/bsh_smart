# Shopping Category Model Assets

Drop your retrained model files here:

- `shopping_category_v2.tflite`
- `shopping_vocab_v2.json`

The app now loads v2 first and automatically falls back to v1 (`shopping_category.tflite` + `shopping_vocab.json`) if v2 is missing or invalid.

## Expected labels order

1. produce
2. dairy
3. meat
4. seafood
5. bakery
6. frozen
7. beverage
8. pantry
9. snacks
10. household
11. pet
12. general

## Notes

- The checked-in `shopping_category_v2.tflite` is currently a placeholder copy of v1 for compatibility.
- Replace it with your retrained v2 model to get actual ML gains.
