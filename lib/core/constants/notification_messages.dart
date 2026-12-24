/// 100 High-CTR, engaging, funny, clever, and curiosity-driven notification messages.
/// Designed specifically for Water Sort / Bottle Puzzle games to drive re-engagement
/// without mentioning boring time intervals like "13 hours".
class NotificationMessage {
  final String title;
  final String body;

  const NotificationMessage(this.title, this.body);
}

class NotificationMessages {
  NotificationMessages._();

  static const List<NotificationMessage> pool = [
    // --- 1 to 20: Clever & Engaging Water Puzzle Hooks ---
    NotificationMessage(
      'Unfinished puzzle waiting! 🧪✨',
      'One clever pour sequence is all it takes to sort the purple layer.',
    ),
    NotificationMessage(
      'Red and Blue are tangled up! 🧩',
      'Use an empty flask strategically to separate every layer cleanly.',
    ),
    NotificationMessage(
      'Bottle 4 needs a clean plan 🧪',
      'Yellow is trapped beneath green — can you find the winning move order?',
    ),
    NotificationMessage(
      'Ready for a quick mental reset? 💧',
      'Take two calm minutes to organize the mixed layers on your board.',
    ),
    NotificationMessage(
      'Your bottles await a master strategist 🎯',
      'Step back in and clear the next stage without using a single hint.',
    ),
    NotificationMessage(
      'Your brain called... 🧠📞',
      'It requested a quick 2-minute soothing color sort right now!',
    ),
    NotificationMessage(
      'Breaking News: Colors Mixed Up! 🚨',
      'Green and yellow are locked in a tricky pattern — time to untangle them.',
    ),
    NotificationMessage(
      'Final move within reach! 📢',
      'Plan two steps ahead and watch the whole shelf lock into place.',
    ),
    NotificationMessage(
      'Spot the key pour! 🍊',
      'An empty glass bottle is open — route the orange layer right into it.',
    ),
    NotificationMessage(
      'Half-sorted shelves need closure! ✨',
      'Clean up those remaining mixed layers and earn a 3-star clear.',
    ),
    NotificationMessage(
      'Precision Pour Challenge ⚠️',
      'Bottle #3 is packed with layers — unlock the sequence to clear it.',
    ),
    NotificationMessage(
      'Liquid Physics Test: Ready? 🌊',
      'Can you solve the next stage with zero undo moves? Prove it!',
    ),
    NotificationMessage(
      'Even Sherlock would pause on this board 🕵️‍♂️',
      'Think your logic is sharp enough? One level will tell the truth.',
    ),
    NotificationMessage(
      'That crisp glass chime awaits 🥂',
      'Tap, pour, and enjoy the satisfying flow of perfectly sorted liquids.',
    ),
    NotificationMessage(
      'Sharpen your focus in 60 seconds 📱',
      'Your next stage is lined up and ready for a clean, tactical clear.',
    ),
    NotificationMessage(
      'Beat the 60-second challenge 💧',
      'Can you read the board and complete the next stage in under a minute?',
    ),
    NotificationMessage(
      'Mindful color sorting session ready 🎨✨',
      'Unwind for 3 minutes with smooth glass physics and calm liquid flow.',
    ),
    NotificationMessage(
      'One empty flask, endless paths 🫙',
      'Use your spare bottle wisely to isolate the gold liquid layer.',
    ),
    NotificationMessage(
      'Untangle the color stack 🎨👀',
      'A tricky arrangement is waiting — step in and solve it cleanly.',
    ),
    NotificationMessage(
      'Ready for a crisp tap-and-pour? 👆💧',
      'Jump in for one relaxing logic puzzle and hear that glass clink.',
    ),

    // --- 21 to 40: Challenge & Curiosity Hooks ---
    NotificationMessage(
      '99% of players get stuck here 🤯',
      'Do you have the special eye to spot the hidden empty bottle trick?',
    ),
    NotificationMessage(
      'Secret move discovered! 🤫',
      'A brilliant trick solves the next level in just 4 pours. Try it!',
    ),
    NotificationMessage(
      'Is your brain running on 100%? ⚡',
      'Test your sharpness with one quick color puzzle and claim stars!',
    ),
    NotificationMessage(
      'Someone just beat your high score! 🏆',
      'Check the global leaderboard and reclaim your golden crown now.',
    ),
    NotificationMessage(
      'Only high-IQ players pass this stage 🧩',
      'Are you built different? Let\'s see how many moves it takes you.',
    ),
    NotificationMessage(
      'Free coins waiting to be collected! 🪙✨',
      'Your daily streak and star chests are ready for the taking.',
    ),
    NotificationMessage(
      'Can you do it without pressing Undo? 🎯',
      'True puzzle masters never back down. Prove your skill right now.',
    ),
    NotificationMessage(
      'Your logic skills are getting rusty! 🛠️',
      'Polish them up with a quick 3-star victory in level challenge.',
    ),
    NotificationMessage(
      'The hardest puzzle of the day is ready 🥊',
      'Think you can clear all 8 tubes on your very first attempt?',
    ),
    NotificationMessage(
      'Your crown is slipping... 👑',
      'Other players are climbing the global leaderboard. Defend your rank!',
    ),
    NotificationMessage(
      'A mystery level awaits your tap 🗝️',
      'Unlock fresh bottle skins and show everyone your collection.',
    ),
    NotificationMessage(
      'Pop quiz for your brain 🧠💡',
      'Yellow on pink, or blue on green? Choose the right pour sequence!',
    ),
    NotificationMessage(
      'You were so close to 3 stars! ⭐⭐⭐',
      'Replay the stage, grab the clean run, and fill your star bank.',
    ),
    NotificationMessage(
      'The ultimate glass skin is in shop! 🧪✨',
      'Use your coins and customize your set for maximum bragging rights.',
    ),
    NotificationMessage(
      'Don’t look at this notification! 🙈',
      'Unless you’re ready for the most addictive color puzzle of your life.',
    ),
    NotificationMessage(
      '3 moves away from pure perfection ✨',
      'Your puzzle progress is saved and waiting for your grand return.',
    ),
    NotificationMessage(
      'Top players are watching the board 👁️',
      'Your country flag is representing! Push higher into the top 3!',
    ),
    NotificationMessage(
      'A quick challenge before your day goes on ⏱️',
      'Beat 1 level in under 45 seconds to keep your cognitive edge sharp.',
    ),
    NotificationMessage(
      'Are you a Liquid Grandmaster? 🧙‍♂️',
      'Only one way to find out. Clear the board with 0 hint assists!',
    ),
    NotificationMessage(
      'Bottle #2 has a question for you 🤔',
      'Why aren\'t you pouring? Come show us your master strategist mind.',
    ),

    // --- 41 to 60: Relaxation & ASMR Satisfying Vibes ---
    NotificationMessage(
      'Time to de-stress with pure ASMR 🎧💧',
      'Put your earphones on, tap a bottle, and hear that soothing trickle.',
    ),
    NotificationMessage(
      'Take a deep breath... and pour 🧘‍♀️',
      'Release the tension of the day with calm, crystal-clear water colors.',
    ),
    NotificationMessage(
      'Your personal zen garden is open 🌸',
      'No timers, no rush, just pure satisfying liquid flowing into place.',
    ),
    NotificationMessage(
      'The most satisfying sound in the world 🎶',
      'Tap to hear the crystal glass chime. Instant satisfaction guaranteed.',
    ),
    NotificationMessage(
      'Need a quick mind-refreshing break? ☕',
      'Leave your worries behind and organize some gorgeous pastel hues.',
    ),
    NotificationMessage(
      'Watching water flow heals the soul 🌊',
      'Sit back, relax, and sort clean liquid layers one by one.',
    ),
    NotificationMessage(
      'Pure visual satisfaction awaits ✨',
      'Nothing feels better than capping off that final single-color bottle.',
    ),
    NotificationMessage(
      'Soft water drops calling your name 💧',
      'A quiet, soothing puzzle break is ready whenever you are.',
    ),
    NotificationMessage(
      'Unwind your thoughts right now 🍃',
      'Clear the mental clutter by clearing the color bottles on screen.',
    ),
    NotificationMessage(
      'Smooth, liquid perfection 🪄',
      'Watch the vibrant colors glide seamlessly from flask to flask.',
    ),
    NotificationMessage(
      'The ultimate chill zone 🛋️',
      'Kick back and enjoy the calming ripple effects of your favorite puzzle.',
    ),
    NotificationMessage(
      'Clean bottles = Clean mind 🫧',
      'Give yourself a rewarding mini-escape with a couple of easy pours.',
    ),
    NotificationMessage(
      'Zero stress, 100% satisfaction 🌈',
      'Just pure relaxing sorting joy waiting at your fingertips.',
    ),
    NotificationMessage(
      'Hear that gentle splash? 💦',
      'Open the game, turn up the sound, and let the ASMR wash over you.',
    ),
    NotificationMessage(
      'Your daily dose of satisfaction 💆',
      'Sort a rainbow, complete a bottle, and feel that instant dopamine.',
    ),
    NotificationMessage(
      'Refresh your mind with vibrant colors ✨',
      'Smooth, vibrant liquids waiting for your strategic moves.',
    ),
    NotificationMessage(
      'Peace and quiet in your pocket 🕊️',
      'Escape into the soothing world of liquid sorting for a few minutes.',
    ),
    NotificationMessage(
      'A relaxing puzzle break today! ✨',
      'Let the vibrant water colors brighten up your afternoon.',
    ),
    NotificationMessage(
      'Crisp. Clean. Sorted. 🧊',
      'Finish what you started and enjoy the neat rows of pure color.',
    ),
    NotificationMessage(
      'The soothing trickle of success 🏆💧',
      'Pour your way to a peaceful victory right before you wrap up.',
    ),

    // --- 61 to 80: Witty, Playful & Dramatic Humor ---
    NotificationMessage(
      'Plot twist: The yellow liquid won! 🏆💛',
      'Unless you come in and pour the red on top of it right now!',
    ),
    NotificationMessage(
      'Our bottles have developed feelings ❤️🧪',
      'And their feelings say: "Where is our favorite player today?!"',
    ),
    NotificationMessage(
      'Your thumb is getting bored 🥱',
      'Give it some action with the world’s most addictive water sorting game.',
    ),
    NotificationMessage(
      'Don’t let the colors mix forever! 🎨😱',
      'A chaotic bottle is a tragic bottle. Be the hero they deserve.',
    ),
    NotificationMessage(
      'FBI called: Illegal color mixing detected 🚨',
      'Please report to your phone screen immediately to restore order!',
    ),
    NotificationMessage(
      'We promise not to judge your undo count 🙈',
      'Come back and try that tricky puzzle one more time in peace.',
    ),
    NotificationMessage(
      'The water bottles are gossiping about you 🗣️',
      'They\'re wondering if you got stuck on that last tricky puzzle!',
    ),
    NotificationMessage(
      'Houston, we have a color problem 🚀',
      'Too many mixed flasks on deck. Requesting immediate commander input.',
    ),
    NotificationMessage(
      'Your coffee is hot, bottles are cold ☕🧊',
      'The perfect combo for a quick 2-minute sorting masterclass.',
    ),
    NotificationMessage(
      'Roses are red, violets are blue... 🌹💙',
      'The bottles are mixed, and waiting for you!',
    ),
    NotificationMessage(
      'Did someone say "Triple Star Victory"? ⭐⭐⭐',
      'The crown is waiting on the podium. Claim your bragging rights.',
    ),
    NotificationMessage(
      'Warning: Highly addictive water inside ⚠️',
      'Tap at your own risk — you might end up clearing 10 levels!',
    ),
    NotificationMessage(
      'The green bottle feels left out 🥺💚',
      'Everyone else has pure colors except it. Fix it up real quick!',
    ),
    NotificationMessage(
      'Your puzzle mojo is calling 📞✨',
      'Don’t leave it on voicemail. Pick up and pour like a champion.',
    ),
    NotificationMessage(
      'Are you smarter than a bottle of water? 🧪🧐',
      'It’s tricky, but we know you’ve got the strategic genius.',
    ),
    NotificationMessage(
      'Level complete dopamine hit ready 💉🎉',
      'One tap, two pours, and that sweet sweet victory confetti!',
    ),
    NotificationMessage(
      'Liquid harmony is 1 tap away 🎶',
      'Restore order to the universe with one perfectly timed pour.',
    ),
    NotificationMessage(
      'No math, no timer, just vibes 😎',
      'Sit back and sort some beautiful water drops at your own pace.',
    ),
    NotificationMessage(
      'The neon skin is calling your name ✨',
      'Stack your coins and unlock that gorgeous glowing bottle!',
    ),
    NotificationMessage(
      'Did you forget your daily star streak? ⭐🔥',
      'Keep the momentum rolling and climb higher on the leaderboard.',
    ),

    // --- 81 to 100: Direct Hook & Irresistible CTA ---
    NotificationMessage(
      'One quick tap = Pure satisfaction 🤌',
      'Clear your mind and conquer the next water puzzle stage right now.',
    ),
    NotificationMessage(
      'Can you crack the 4-bottle puzzle? 🧩',
      'Looks simple at first, but takes genuine smarts to solve clean.',
    ),
    NotificationMessage(
      'You left one empty bottle waiting! 🫙',
      'It’s waiting for the final layer of violet to finish the stage.',
    ),
    NotificationMessage(
      'New global challengers just ranked up 📈',
      'Check where your name stands and pour your way back to #1.',
    ),
    NotificationMessage(
      'The sweetest sound on your phone 🔊💧',
      'Tap, clink, pour! Treat yourself to a 2-minute casual break.',
    ),
    NotificationMessage(
      'Your brain needs this workout 🏋️‍♂️🧠',
      'Light, fun, colorful reasoning that keeps your mind feeling sharp.',
    ),
    NotificationMessage(
      'Look at that mixed-up flask... 🎨',
      'Doesn\'t it just bother your soul? Come sort it in 3 easy moves!',
    ),
    NotificationMessage(
      'Ready for the victory fanfare? 🎺🎉',
      'One puzzle stands between you and your next shiny badge.',
    ),
    NotificationMessage(
      'Who needs stress when you have water sort? 🧘‍♂️',
      'Wash away the afternoon fatigue with crisp liquid graphics.',
    ),
    NotificationMessage(
      'The colors miss your touch 🎨✨',
      'Give them a gentle swirl and watch them settle into place.',
    ),
    NotificationMessage(
      'A true master never leaves bottles half-full 🥛',
      'Fill them to the brim and claim your full 3-star rating!',
    ),
    NotificationMessage(
      'Today\'s mystery bottle is waiting 🎁',
      'Tap in to see what vibrant colors are bubbling up next.',
    ),
    NotificationMessage(
      'Quick! The puzzle is waiting for you ⏳',
      'Grab your favorite seat and knock out a quick level victory.',
    ),
    NotificationMessage(
      'Your daily puzzle break is served 🍽️💧',
      'Fresh, colorful, and 100% satisfying to solve.',
    ),
    NotificationMessage(
      'Can you spot the first pour move? 👀',
      'Take a quick peek and see if you can solve it in your head first.',
    ),
    NotificationMessage(
      'The colors are ready to dance 💃💧',
      'Tap to start the flow and enjoy the fluid animation show.',
    ),
    NotificationMessage(
      'Just one level... we promise 😉',
      'You know how good that completion sound feels. Jump back in!',
    ),
    NotificationMessage(
      'Unlock the satisfaction vault 🗝️✨',
      'Every bottle you complete brings you closer to top player glory.',
    ),
    NotificationMessage(
      'A splash of brilliance needed here! 🧠💧',
      'Step up, tap the right flask, and watch everything fall into place.',
    ),
    NotificationMessage(
      'The water is warm and ready for you 🌊',
      'Come join the fun, sort the rainbow, and claim your victory!',
    ),
  ];
}
