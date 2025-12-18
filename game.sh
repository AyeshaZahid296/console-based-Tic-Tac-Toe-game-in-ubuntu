#!/usr/bin/env bash
# Tic-Tac-Toe AI: Zero-Delay Version

# ========================= COLORS =========================
RED="\e[31m"
GREEN="\e[32m"
YELLOW="\e[33m"
BLUE="\e[34m"
CYAN="\e[36m"
RESET="\e[0m"

HUMAN_COLOR="${GREEN}X${RESET}"
AI_COLOR="${RED}O${RESET}"

# ========================= GLOBALS =========================
BOARD=(1 2 3 4 5 6 7 8 9)
HUMAN="X"
AI="O"
SCORE_FILE="scores.txt"
PLAYER_NAME=""

# ========================= PRINT BOARD =========================
print_board() {
  local b=("${BOARD[@]}")
  color_cell() {
    [[ "$1" == "X" ]] && echo -ne "$HUMAN_COLOR" && return
    [[ "$1" == "O" ]] && echo -ne "$AI_COLOR" && return
    echo -n "$1"
  }
  echo -e "\n"
  echo " $(color_cell "${b[0]}") | $(color_cell "${b[1]}") | $(color_cell "${b[2]}") "
  echo "---+---+---"
  echo " $(color_cell "${b[3]}") | $(color_cell "${b[4]}") | $(color_cell "${b[5]}") "
  echo "---+---+---"
  echo " $(color_cell "${b[6]}") | $(color_cell "${b[7]}") | $(color_cell "${b[8]}") "
  echo -e "$RESET"
}

# ========================= WIN CHECK =========================
is_winner() {
  local p="$1"
  local wins=("0 1 2" "3 4 5" "6 7 8" "0 3 6" "1 4 7" "2 5 8" "0 4 8" "2 4 6")
  for combo in "${wins[@]}"; do
    set -- $combo
    if [[ ${BOARD[$1]} == "$p" && ${BOARD[$2]} == "$p" && ${BOARD[$3]} == "$p" ]]; then
      return 0
    fi
  done
  return 1
}

is_full() {
  for i in "${BOARD[@]}"; do
    [[ $i != "X" && $i != "O" ]] && return 1
  done
  return 0
}

available_moves() {
  local m=()
  for i in "${!BOARD[@]}"; do
    [[ ${BOARD[$i]} != "X" && ${BOARD[$i]} != "O" ]] && m+=("$i")
  done
  echo "${m[@]}"
}

# ========================= DYNAMIC MINIMAX =========================
minimax() {
  local player="$1"
  local depth=$2
  local alpha=$3
  local beta=$4
  local current_max_depth=$5

  if is_winner "$AI"; then echo $((10 - depth)); return; fi
  if is_winner "$HUMAN"; then echo $((depth - 10)); return; fi
  if is_full || [[ $depth -ge $current_max_depth ]]; then echo 0; return; fi

  local moves=($(available_moves))
  
  if [[ "$player" == "$AI" ]]; then
    local best_val=-999
    for idx in "${moves[@]}"; do
      local old_val=${BOARD[$idx]}
      BOARD[$idx]="$AI"
      local score=$(minimax "$HUMAN" $((depth + 1)) $alpha $beta $current_max_depth)
      BOARD[$idx]=$old_val
      [[ $score -gt $best_val ]] && best_val=$score
      [[ $best_val -gt $alpha ]] && alpha=$best_val
      [[ $beta -le $alpha ]] && break
    done
    echo "$best_val"
  else
    local best_val=999
    for idx in "${moves[@]}"; do
      local old_val=${BOARD[$idx]}
      BOARD[$idx]="$HUMAN"
      local score=$(minimax "$AI" $((depth + 1)) $alpha $beta $current_max_depth)
      BOARD[$idx]=$old_val
      [[ $score -lt $best_val ]] && best_val=$score
      [[ $best_val -lt $beta ]] && beta=$best_val
      [[ $beta -le $alpha ]] && break
    done
    echo "$best_val"
  fi
}

# ========================= INSTANT AI MOVE =========================
ai_move() {
  echo -e "$YELLOW AI is thinking...\a $RESET"
  
  local moves=($(available_moves))
  local empty_count=${#moves[@]}

  # 1. Instant Win Check
  for idx in "${moves[@]}"; do
    local old=${BOARD[$idx]}
    BOARD[$idx]="$AI"
    if is_winner "$AI"; then return; fi
    BOARD[$idx]=$old
  done

  # 2. Instant Block Check
  for idx in "${moves[@]}"; do
    local old=${BOARD[$idx]}
    BOARD[$idx]="$HUMAN"
    if is_winner "$HUMAN"; then BOARD[$idx]="$AI"; return; fi
    BOARD[$idx]=$old
  done

  # 3. Opening Book Logic (Prevents delay in 1st/2nd move)
  if [[ $empty_count -ge 8 ]]; then
    # Agar human ne corner ya edge liya hai, AI hamesha center lega
    if [[ ${BOARD[4]} == "5" ]]; then BOARD[4]="$AI"; return;
    else BOARD[0]="$AI"; return; fi # Agar human ne center liya, AI corner lega
  fi

  # 4. Pattern Defense (For 2nd AI move delay)
  if [[ $empty_count -eq 7 ]]; then
    # Agar center occupied hai, corners ko block karein
    local corners=(0 2 6 8)
    for c in "${corners[@]}"; do
      if [[ ${BOARD[$c]} != "X" && ${BOARD[$c]} != "O" ]]; then
        BOARD[$c]="$AI"; return
      fi
    done
  fi

  # 5. Dynamic Minimax (Optimized depth)
  local d_depth=4
  [[ $empty_count -le 6 ]] && d_depth=6
  [[ $empty_count -le 4 ]] && d_depth=9

  local best_score=-999
  local move=-1

  for idx in "${moves[@]}"; do
    local old_val=${BOARD[$idx]}
    BOARD[$idx]="$AI"
    local score=$(minimax "$HUMAN" 0 -999 999 $d_depth)
    BOARD[$idx]=$old_val
    if [[ $score -gt $best_score ]]; then
      best_score=$score
      move=$idx
    fi
  done
  BOARD[$move]="$AI"
}

# ========================= GAME LOGIC =========================
human_move() {
  while true; do
    read -p "Your move (1-9): " mv
    [[ ! "$mv" =~ ^[1-9]$ ]] && echo -e "\a${RED}Invalid!${RESET}" && continue
    local idx=$((mv-1))
    [[ ${BOARD[$idx]} == "X" || ${BOARD[$idx]} == "O" ]] && echo -e "\a${RED}Taken!${RESET}" && continue
    BOARD[$idx]="$HUMAN"
    break
  done
}

save_score() { echo "$PLAYER_NAME,$1" >> "$SCORE_FILE"; }

show_scores() {
  echo -e "$YELLOW\n========= SCORE BOARD =========$RESET"
  [[ ! -f $SCORE_FILE ]] && { echo "No records yet."; return; }
  printf "%-20s %-10s\n" "PLAYER" "RESULT"
  while IFS=',' read -r name result; do printf "%-20s %-10s\n" "$name" "$result"; done < "$SCORE_FILE"
}

play_game() {
  BOARD=(1 2 3 4 5 6 7 8 9)
  echo -e "$BLUE\nWelcome $PLAYER_NAME!$RESET"
  print_board
  while true; do
    human_move
    print_board
    if is_winner "$HUMAN"; then echo -e "\a${GREEN}YOU WON!${RESET}"; save_score "WIN"; break; fi
    if is_full; then echo -e "\a${YELLOW}TIE!${RESET}"; save_score "TIE"; break; fi
    ai_move
    print_board
    if is_winner "$AI"; then echo -e "\a${RED}AI WON!${RESET}"; save_score "LOSS"; break; fi
    if is_full; then echo -e "\a${YELLOW}TIE!${RESET}"; save_score "TIE"; break; fi
  done
}

main_menu() {
  while true; do
    echo -e "$CYAN\n1) Start  2) Scores  3) Quit"
    read -p "Choice: " choice
    case $choice in
      1) play_game ;;
      2) show_scores ;;
      3) exit ;;
    esac
  done
}

clear
echo -e "$GREEN"
echo "----------------------------------"
echo "      Tic-Tac-Toe Minimax AI      "
echo "----------------------------------"
echo -e "$RESET"
read -p "Enter name: " PLAYER_NAME
main_menu