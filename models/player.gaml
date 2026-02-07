/**
* Name: player
* Based on the internal empty template. 
* Author: Nguyen Thanh Tung, Nguyen Viet Tung
* Tags: 
*/



model cs_model
import "./gun.gaml"
import "./map.gaml"

global {

	int start_money <- 0;
	
	
	int ct_money <- start_money;
	int t_money <- start_money;
	
	int money_cap <- 1000;
	
	
	
	float perception_distance <- 50.0;
	float fov <- 45.0;
	float player_size <- 2.5;
	float max_health <- 100.0;
	float player_speed <- 10.0;
	float ct_hiding_prob <- 0.5;
	
	
	bool is_testing_player <- true;	
	
	bool bomb_dropped <- false;
	bool bomb_planted <- false;
	point bomb_location <- {0, 0};
	int plant_time <- 10;
	
	float bomb_guard_distance <- 25.0;
	int defuse_progress <- 0;
}

species player skills: [moving] {
	float health <- max_health;
	float speed;
	rgb player_color;
	
	gun weapon;
	
	float heading <- rnd(360.0);
	
	geometry perceived_area;
	
	list<player> enemies;
	
	bool in_action <- false;

	
		
	init {
		do equip_gun(one_of(pistol));
	}
	
	action equip_gun(gun g) {
		weapon <- g;
		speed <- player_speed * (1 - weapon.speed_decrease);
	}
	
	
	reflex shoot_in_perception when: !in_action {
		player enemy_in_range <- one_of(enemies);
		if (enemy_in_range != nil) {
			do shoot(enemy_in_range);
		}
	}

	
	action shoot(player enemy) {
		heading <- towards(location, enemy.location);
		
		if not flip(weapon.accuracy) {
			// missed
			return;
		}
		
		bool enemie_died <- false;
				
		ask enemy {
			health <- health - myself.weapon.damage;	
			if (health <= 0.0) {
				enemie_died <- true;
				do will_die;
			}
		}
		
		
		if enemie_died {
			do killed_enemie;
		}
		
	}
	action killed_enemie {
	}
	
	action will_die {
		do die;
	}
	
   	point target;
    int stuck_counter <- 0;
    
    action move_to_target(point goal) {
        point old_location <- copy(location);
        float dist <- location distance_to goal;
        geometry free_space <- one_of(game_map).free_space;
        
        if (dist > 0.1) {
            point direction <- (goal - location) / dist;
            point next_loc <- location + (direction * speed);
            
            if (free_space covers next_loc) {
                location <- next_loc;
                heading <- towards(old_location, location);
                stuck_counter <- 0;
            } else {
                stuck_counter <- stuck_counter + 1;
                
                float base_angle <- towards(location, goal);
                list<float> try_angles <- [base_angle + 30, base_angle - 30, base_angle + 60, base_angle - 60, 
                                           base_angle + 90, base_angle - 90, base_angle + 120, base_angle - 120];
                
                bool moved <- false;
                loop angle over: try_angles {
                    float rad <- angle * #pi / 180;
                    point test_loc <- location + {cos(rad) * speed, sin(rad) * speed};
                    
                    if (free_space covers test_loc) {
                        location <- test_loc;
                        heading <- angle;
                        moved <- true;
                        stuck_counter <- 0;
                        break;
                    }
                }
                
                if (!moved and stuck_counter > 20) {
                    do wander speed: speed  amplitude: 360.0 bounds: one_of(game_map).free_space;
                    stuck_counter <- 0;
                }
            }
        }
   
	}
    
	
	reflex update_perception {
		do update_perception;
	}
	
	action update_perception {
		perceived_area <- (cone(heading-fov,heading+fov) intersection world.shape) 
			intersection circle(perception_distance); 
		
	
		if (perceived_area != nil) and (not is_testing_player) {
			perceived_area <- perceived_area masked_by(one_of(game_map).obstacles, 120);

		}
	}
	
	
	
	aspect draw_agent {
		draw circle(player_size) color: player_color;
	}
	
	aspect draw_health {
		float base_health_size <- player_size * 2;
		float remaining_health_size <- base_health_size * health / max_health;
		
		float health_bar_y <- location.y - player_size - 1#m;
		
		float remaining_health_x <- location.x - (base_health_size - remaining_health_size) / 2;
		
		// base of health bar
		draw rectangle(base_health_size, 0.5#m) at: {location.x, health_bar_y} color: #black;
		// remaining health
		draw rectangle(remaining_health_size, 0.5#m) at: {remaining_health_x, health_bar_y} color: #red;
		
	}
	
	aspect perception {
		if (perceived_area != nil) {
			draw perceived_area color: #black;
		}
	}
	
	aspect draw_gun {
		float gun_size <- player_size * (weapon is pistol? 1 : 1.5);
		rgb gun_color <- weapon is pistol? #gray : #black;
			draw rectangle(gun_size, 1#m) rotate: heading color: gun_color;
	}	
	
	aspect draw_target {
		int a <- index;
	 	if target != nil {
            draw circle(0.5) at: target color: #yellow;
            draw string(index) color: #black font: font("Arial", 18, #bold) at: target;
        }
	}
	
	aspect draw_id {
		draw string(index) color: #black font: font("Arial", 18, #bold) at: {location.x, location.y + player_size + 1};
	}
}

species terrorist parent: player {
	rgb player_color <- #red update: has_bomb? #purple : #red;
	
	list<player> enemies update: counter_terrorist inside perceived_area;
	
	bool has_bomb <- false;
	bool is_planting <- false;
	int plant_progress <- 0;
	
	bool in_action <- false update: is_planting;
	
	bool is_guarding <- false;
	
	bool is_getting_bomb <- false;
	
	
	reflex roam when: !has_bomb and !is_planting and !is_guarding {
	 	if (target = nil) or ((location distance_to target) < 3.0) {
            target <- any_location_in(one_of(game_map).free_space);
        }
        do move_to_target(target);
	}
	
	reflex go_plant when: !is_planting and !bomb_planted and has_bomb {
        
        target <- any_location_in(one_of(game_map).bomb_site);
        
        do move_to_target(target);
	}
	
	
	
	reflex guard when: is_guarding {
        if (location distance_to bomb_location > bomb_guard_distance) {
            geometry defend_area <- one_of(game_map).free_space intersection (circle(bomb_guard_distance) at_location bomb_location);
            if (defend_area != nil and defend_area.area > 0) {
                target <- any_location_in(defend_area);
            } else {
                target <- bomb_location;
            }
        	 do move_to_target(target);
        } else {
        	if empty(enemies) {
		 		heading <- heading + 20.0;
			}
        }
	}
	
	
	
	 reflex plant_bomb when: has_bomb and !bomb_planted {
	 	game_map m <- one_of(game_map);
        if (location distance_to target) < 1.0 {
            is_planting <- true;
            plant_progress <- plant_progress + 1;
            
            if (plant_progress >= plant_time) {
                bomb_planted <- true;
                bomb_location <- location;
                has_bomb <- false;
                is_planting <- false;
                plant_progress <- 0;
                
                write "*** BOMB PLANTED at " + bomb_location + " ***";
            }
        } else {
            is_planting <- false;
            plant_progress <- 0;
        }
    }
    
    
    reflex go_get_bomb when:  is_getting_bomb {
  		if !bomb_dropped  {
  			is_getting_bomb <- false;
  		}	
  
   		if ((location distance_to bomb_location) > 1.0) {
            target <- bomb_location;
            do move_to_target(target);
        } else {
        	bomb_dropped <- false;
        	has_bomb <- true;
        	is_getting_bomb <- false;
        }
        
       
    }
    
    action will_die {
    	if has_bomb {
			bomb_dropped <- true;    		
    		bomb_location <- location;
    	}

    	do die;
    }
    
    action killed_enemie {
		t_money <- min(t_money + weapon.reward, money_cap);
	}
}




species counter_terrorist parent: player {
	rgb player_color <- #blue update: is_defuser ? #cyan : #blue ;
	
	list<player> enemies update: terrorist inside perceived_area;
	
	bool is_hiding;
	point hiding_spot;
	
	bool is_defusing <- false;
	bool in_action <- false update: is_defusing;
	
	bool is_defuser <- false;
	bool is_guarding <- false;
	
	init {
		if (flip(ct_hiding_prob)) {
                is_hiding <- true;
                hiding_spot <- any_location_in(one_of(game_map).bomb_site);
            }
	}
	
	reflex go_hide when: !is_defuser and is_hiding and !is_guarding {
		if (location distance_to hiding_spot) > 2.0 {
	    	do move_to_target(hiding_spot);
		} else {
			is_guarding <- true;
		}
	}
	
	reflex guard when: !is_defuser and is_hiding and is_guarding {
		if empty(enemies) {
		 	heading <- heading + 20.0;
		}
	}
	
	reflex roam when: !is_defuser and !is_hiding and !is_defusing {
	 	if (target = nil) or ((location distance_to target) < 3.0) {
            target <- any_location_in(one_of(game_map).free_space);
        }
        do move_to_target(target);
	}
	
	reflex go_to_defuse when: is_defuser {

		if (location distance_to bomb_location >= 1) {
        	do move_to_target(bomb_location);
        } 
	}
	

	reflex defuse_bomb when: is_defuser {
        if (location distance_to bomb_location < 1.1) {
            is_defusing <- true;
            defuse_progress <- defuse_progress + 1;
        } else {
            is_defusing <- false;
        }
    }
	
	
	action killed_enemie {
		ct_money <- min(ct_money + weapon.reward, money_cap);
	}
	
}


experiment player_test type: gui {
		int no_player_per_team <- 5;
		
		parameter "Number of players per team" var: no_player_per_team min:1 max:5;
	init {
		create pistol;
		create rifle;
		create game_map;

		create terrorist number: no_player_per_team {
			do update_perception;
		}
		create counter_terrorist number: no_player_per_team {
			do update_perception;
		}
		
	}
	
	
	output {
		display view type: 2d {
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
		}
	}
}
