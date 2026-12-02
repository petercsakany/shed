# Shed

A solo Flutter card game for one human and one to three AI opponents.

**Play it in your browser: https://petercsakany.github.io/shed/**

```sh
flutter pub get
flutter run -d chrome
```

Choose the number of opponents and deal. Everyone gets three face-down cards
and six in hand; pick three of the six to place face up (or use Auto pick).
You lead each round. Select one or more
cards of the same rank, then play them. Draw back to three while the stock lasts.
When your hand is empty, use your face-up cards, then flip your face-down cards
one at a time.

Match or beat the pile's top rank. A five requires a strictly lower rank. Twos
and tens can be played at any time. A two resets the rank requirement. A ten
or four consecutive cards of one rank burns the pile and gives the same player
another turn if they still have cards. You may take the pile instead of playing
(sometimes a smart move), and must if you cannot play.
The last player with cards loses.
