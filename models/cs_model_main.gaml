/**
* Name: cs_model
* Based on the internal empty template. 
* Author: Nguyen Thanh Tung, Nguyen Viet Tung
* Tags: 
*/


model cs_model
import "./player.gaml"
import "./map.gaml"

global {
	// Set to false to draw perception insection with map obstacles
	bool is_testing_player <- false;
	
	// Show grid or not 
	bool draw_grid <- false;
	
	
	// Number of players param
	int no_start_ct_player <- 5;
	int no_start_t_player <- 5;
	
	
	// Player params
	float perception_distance <- 40.0;
	float fov <- 30.0;
	float player_size <- 1.5;
	float max_health <- 200.0;
	float player_speed <- 5.0;
	 
	
	// Gun parameters
	float rifle_damage <- 25.0;
	float rifle_accuracy <- 0.4;
	float rifle_speed_decrease <- 0.6;
	
	float pistol_damage <- 15.0;
	float pistol_accuracy <- 0.9;
	float pistol_speed_decrease <- 0.1;
	
	// Money params
	int money_cap <- 600;
	int start_money <- 0;
	
	int win_money <- 100;
	int lose_money <- 150;
	
	int rifle_cost <- 100;
	int rifle_reward <- 20;
	int pistol_reward <- 25;

	// Money strategy params
	float ct_spend_percent <- 1.0;
	float t_spend_percent <- 1.0;
	
	// Teams money state
	int ct_money <- start_money;
	int t_money <- start_money;
	
	
	
	// Bomb params
    int plant_time <- 20; 
    int explode_time <- 200;
    int defuse_time <- 20;
	
	// Bomb state
	bool bomb_dropped <- false;
    bool bomb_planted <- false;
    point bomb_location;
    int bomb_timer <- 0;
    
    // Bomb update
     reflex bomb_tick when: bomb_planted {
    	bomb_timer <- bomb_timer + 1;
    }
 
    
    // CT strategies params
    float ct_hiding_prob <- 0.5;
    int no_defusers <- 2;
    
    // CT strategies state
    int current_defusers <- 0 update: counter_terrorist count (each.is_defuser);
    
    // CT strategies update
    reflex assign_defusser when: bomb_planted and (current_defusers < no_defusers){
		ask (no_defusers - current_defusers) among (counter_terrorist where (each.is_defuser = false)) { is_defuser <- true; }
	}

	// T strategies params
    float bomb_guard_distance <- 10.0;
    int no_getting_bomb <- 2;
    int no_bomb_guards <- 2;
    
    // T strategies state
    int current_bomb_guards <- 0 update: terrorist count (each.is_guarding);
    int current_getting_bomb <- 0 update: terrorist count (each.is_getting_bomb);
    
    // CT strategies update
	reflex assign_bomb_guard when: bomb_planted and (current_bomb_guards < no_bomb_guards) {
		ask (no_bomb_guards - current_bomb_guards) among (terrorist where (each.is_guarding = false)) { is_guarding <- true; }
	}
	
	reflex assign_go_get_bomb when: bomb_dropped and (current_getting_bomb < no_getting_bomb) {
		ask (no_getting_bomb - current_getting_bomb) among (terrorist where (each.is_getting_bomb = false)) { is_getting_bomb <- true; }
	}
    
    // Score
    int t_score <- 0;
    int ct_score <- 0;
    
    // Round params
    int round_time <- 500;
   	int no_rounds <- 10;
    
    // Round state
	int round_timer <- 0 update: round_timer + 1;
    bool round_over <- false;
    int current_round <- 0;
    bool game_over <- false;
    
    // No current players
    int no_terrorists <- no_start_t_player update: length(terrorist);
	int no_counter_terrorists <- no_start_ct_player update: length(counter_terrorist);

	// Round update
	reflex check_round_end when: !round_over {
		// CT kills all T
		if no_terrorists = 0 {
			round_over <- true;
			ct_score <- ct_score + 1;
			ct_money <- ct_money + win_money;
			t_money <- t_money + lose_money;
			write "CT won by killing all T";
			return;
		}
		
		// T kills all CT
		if no_counter_terrorists = 0 {
			round_over <- true;
			t_score <- t_score + 1;
			t_money <- t_money + win_money;
			ct_money <- ct_money + lose_money;
			write "T won by killing all CT";
			return;
		}
		
		// Bomb explodes
		if bomb_planted and (bomb_timer >= explode_time) {
			round_over <- true;
			t_score <- t_score + 1;
			t_money <- t_money + win_money;
			ct_money <- ct_money + lose_money;
			write "T won by bomb explode";
			return;
		}
		
		// Bomb difused
		if bomb_planted and (defuse_progress >= defuse_time) {
			round_over <- true;
			ct_score <- ct_score + 1;
			ct_money <- ct_money + win_money;
			t_money <- t_money + lose_money;
			write "CT won by defusing bomb";
			return;
		}
		
		// Out of time
		if round_timer >= round_time {
			round_over <- true;
			ct_score <- ct_score + 1;
			ct_money <- ct_money + win_money;
			t_money <- t_money + lose_money;
			write "CT won by time over";
			return;
		}
		
	}
	
	reflex next_round when: round_over {
		current_round <- current_round + 1;
		
		if current_round < no_rounds {
			do setup_round;
			round_over <- false;
		} else {
			game_over <- true;
		}
	}
	
	bool is_batch <- false;
	reflex stop_game when: game_over and not (is_batch) {
		do pause;
	}
	
	action setup_round {
		bomb_dropped <- false;
	    bomb_planted <- false;
	    bomb_timer <- 0;
	    defuse_progress <- 0;
	    round_timer <- 0;
		
		int t_remaining_rifle <- terrorist count (each.weapon is rifle);
		int ct_remaining_rifle <- terrorist count (each.weapon is rifle);
		
		ask terrorist { do die; }
		ask counter_terrorist { do die; }
		
		create terrorist number: no_start_t_player {
			location <- any_location_in(one_of(game_map).t_spawn_area);
			do update_perception;
		}
		
		ask one_of(terrorist) { has_bomb <- true; }
		
		int t_money_to_spend <- int(t_money * t_spend_percent);
		int t_no_rifle <- int(t_money_to_spend / rifle_cost);
		t_no_rifle <- min(t_no_rifle, no_start_t_player - t_remaining_rifle);
		
		ask (t_no_rifle + t_remaining_rifle) among terrorist {
			do equip_gun(one_of(rifle));
		}
		t_money <- t_money - t_no_rifle * rifle_cost;
	
		
		create counter_terrorist number: no_start_ct_player {
			location <- any_location_in(one_of(game_map).ct_spawn_area);
			do update_perception;
		}
		
		int ct_money_to_spend <- int(ct_money * ct_spend_percent);
		int ct_no_rifle <- int(ct_money_to_spend / rifle_cost);
		ct_no_rifle <- min(ct_no_rifle, no_start_ct_player - ct_remaining_rifle);
		
		ask (ct_no_rifle + ct_remaining_rifle) among counter_terrorist {
			do equip_gun(one_of(rifle));
		}
		
		ct_money <- ct_money - ct_no_rifle * rifle_cost;
		
	}
	
	init {
		create pistol;
		create rifle;
		create game_map;
		
		do setup_round;
	}
}



experiment cs_experiment type: gui {
	parameter "Number of starting counter terrorists" var: no_start_ct_player min: 1 max: 5 category: "Team params";
	parameter "Number of starting terrorists" var: no_start_t_player min: 1 max: 5 category: "Team params";
	
	parameter "Perception distance" var: perception_distance min: 30.0 max:80.0 category: "Player params";
	parameter "Field of view" var: fov min: 20.0 max: 60.0 category: "Player params";
	parameter "Size" var: player_size min: 1.0 max:2.0 step: 0.1 category: "Player params";
	parameter "Max health" var: max_health min: 100.0 max: 1000.0 category: "Player params";
	parameter "Speed" var: player_speed min: 3.0 max: 8.0 category: "Player params";
	
	parameter "Rifle damage" var: rifle_damage min: 1.0 max: 100.0 category: "Gun params";
	parameter "Rifle accuracy" var: rifle_accuracy min: 0.1 max: 1.0 category: "Gun params";
	parameter "Rifle speed decrease" var: rifle_speed_decrease min: 0.1 max: 0.9 category: "Gun params";
	parameter "Pistol damage" var: pistol_damage min: 1.0 max: 100.0 category: "Gun params";
	parameter "Pistol accuracy" var: pistol_accuracy min: 0.1 max: 1.0 category: "Gun params";
	parameter "Pistol speed decrease" var: pistol_speed_decrease min: 0.1 max: 0.9 category: "Gun params";
	
	parameter "Max money for each team" var: money_cap min: 200 max: 1000 category: "Money params";
	parameter "Starting money at round 0 for each team" var: start_money min: 0 max: 500 category: "Money params";
	parameter "Money awarded when wining a round" var: win_money min: 50 max: 500 category: "Money params";
	parameter "Money awarded when losing a round" var: lose_money min: 50 max: 500 category: "Money params";
	parameter "Money needed to buy a rifle" var: rifle_cost min: 50 max: 250 category: "Money params";
	parameter "Money awared when killing an enemy using a rifle" var: rifle_reward min: 10 max: 50 category: "Money params";
	parameter "Money awared when killing an enemy using a pistol" var: pistol_reward min: 10 max: 50 category: "Money params";
	
	parameter "CT % money spending" var: ct_spend_percent min: 0.0 max: 1.0 category: "Money strategy params";
	parameter "T % money spending" var: t_spend_percent min: 0.0 max: 1.0 category: "Money strategy params";
	
	parameter "Number of cycles take to plan bomb" var: plant_time min: 10 max: 80 category: "Bomb params"; 
    parameter "Number of cycles take for bomb to explode" var: explode_time min: 150 max: 250 category: "Bomb params";
    parameter "Number of cycles take to defuse bomb" var: defuse_time min: 20 max: 80 category: "Bomb params";
    
    parameter "Probability for CT to go hide" var: ct_hiding_prob min: 0.0 max: 1.0 category: "CT strategy params";
    parameter "How many CT will try to defuse" var: no_defusers min: 1 max: no_start_ct_player category: "CT strategy params";
    
	parameter "Area radius for guarding bomb" var: bomb_guard_distance min: 0.0 max: 20.0 category: "T strategy params";
    parameter "How many T will try to get bomb when dropped" var: no_getting_bomb min: 1 max: no_start_t_player category: "T strategy params";
    parameter "How many T will guard bomb after planted" var: no_bomb_guards min: 1 max: no_start_t_player category: "T strategy params";
    
    parameter "Max number of cycles for a round" var: round_time min: 300 max: 800 category: "Round params";
   	parameter "Number of round" var: no_rounds min:1 max: 30 category: "Round params";
	
	output {
		display view type: 2d {
			species game_map aspect: draw_map;
			
			species terrorist aspect: draw_agent;
			species terrorist aspect: draw_health;
			species terrorist aspect: draw_gun;
			species terrorist aspect: draw_id;	
			species terrorist aspect: draw_target;
			species terrorist aspect: perception transparency: 0.8;
			
			species counter_terrorist aspect: draw_agent;
			species counter_terrorist aspect: draw_health;
			species counter_terrorist aspect: draw_gun;
			species counter_terrorist aspect: draw_id;
			species counter_terrorist aspect: draw_target;
			species counter_terrorist aspect: perception transparency: 0.8;
			
			
			
			graphics "bomb" {
                if bomb_planted or bomb_dropped {
                    draw circle(player_size) at: bomb_location color: #purple;
  
                }
                
                if bomb_planted {
					draw "PLANTED" color: #red font: font("Arial", 12, #bold) at: {bomb_location.x, bomb_location.y - 4};
                    // Bomb timer
                    draw "Timer: " + ( explode_time - bomb_timer) + "s" 
                        color: #red font: font("Arial", 10, #bold) 
                        at: {bomb_location.x - 5, bomb_location.y + 5};
                }
                
                if bomb_dropped {
                	draw "DROPPED" color: #red font: font("Arial", 12, #bold) at: {bomb_location.x, bomb_location.y - 4};
                }
            }
		}
		
		display chart type: 2d {
				chart "Team money" type: series size: {0.5, 1} position: {0, 0} {
					data "CT" value: ct_money color: #blue;
					data "T" value: t_money color: #red;
				}
				
				chart "Team score" type: pie size: {0.5, 0.5} position: {0.5, 0} {
					data "CT" value: ct_score color: #blue;
					data "T" value: t_score color: #red;
				}
				
				chart "CT vs T player" type: pie size: {0.5, 0.5} position: {0.5, 0.5} {
					data "CT" value: length(terrorist) color: #blue;
					data "T" value: length(counter_terrorist) color: #red;
				}
			}
		
		monitor "Number of terrorists" value: no_terrorists;
		monitor "Number of counter terrorists" value: no_counter_terrorists;
		monitor "Current round" value: current_round;
		monitor "CT score" value: ct_score;
		monitor "T score" value: t_score;
		monitor "Bomb planted" value: bomb_planted;
		monitor "ETA explode" value: explode_time - bomb_timer;
		monitor "ETA defuse" value: defuse_time - defuse_progress;
		monitor "Round time left" value: round_time - round_timer;
		monitor "ct_money" value: ct_money;
		monitor "t_money" value: t_money;
	}
	
}



experiment ct_strategy_genetic type: batch keep_seed: true repeat: 5 until: game_over {
	init {
		is_batch <- true;
	}
	
    parameter "Probability for CT to go hide" var: ct_hiding_prob min: 0.0 max: 1.0 step: 0.1 category: "CT strategy params";
    parameter "How many CT will try to defuse" var: no_defusers min: 1 max: no_start_ct_player category: "CT strategy params";
    
	method genetic pop_dim: 20 crossover_prob: 0.7 mutation_prob: 0.1 improve_sol: true stochastic_sel: false
	nb_prelim_gen: 5 max_gen: 10  maximize: ct_score aggregation: "avr";
	
	reflex end_of_runs
	{
		ask simulations
		{
			save [ct_hiding_prob,no_defusers,ct_score,cycle] to: "results/ct_strategy_genetic.csv" format:"csv" rewrite:false;
		}
	}
}


experiment t_strategy_genetic type: batch keep_seed: true repeat: 5 until: game_over {
	init {
		is_batch <- true;
		no_start_t_player <- 5;
	}
	
 	parameter "Area radius for guarding bomb" var: bomb_guard_distance min: 0.0 max: 20.0 step: 2.0 category: "T strategy params";
    parameter "How many T will try to get bomb when dropped" var: no_getting_bomb min: 1 max: 5 step: 1 category: "T strategy params";
    parameter "How many T will guard bomb after planted" var: no_bomb_guards min: 1 max: 5 step: 1 category: "T strategy params";
    
	method genetic pop_dim: 10 crossover_prob: 0.7 mutation_prob: 0.1 improve_sol: true stochastic_sel: false
	nb_prelim_gen: 5 max_gen: 5  maximize: t_score aggregation: "avr";
	
	reflex end_of_runs
	{
		ask simulations
		{
			save [bomb_guard_distance,no_getting_bomb,no_bomb_guards,t_score,cycle] to: "results/t_strategy_genetic.csv" format:"csv" rewrite:false;
		}
	}
}

experiment money_exhaustive type: batch keep_seed: true repeat: 5 until: game_over {
	init {
		is_batch <- true;
	}
	
 	parameter "CT % money spending" var: ct_spend_percent min: 0.0 max: 1.0 step: 0.1 category: "Money strategy params";
	parameter "T % money spending" var: t_spend_percent min: 0.0 max: 1.0 step: 0.1 category: "Money strategy params";
	
	reflex end_of_runs
	{
		ask simulations
		{
			save [ct_spend_percent,t_spend_percent,ct_score,t_score,cycle] to: "results/money_exhaustive.csv" format:"csv" rewrite:false;
		}
	}
}


