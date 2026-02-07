/**
* Name: cs_model
* Based on the internal empty template. 
* Author: Nguyen Thanh Tung, Nguyen Viet Tung
* Tags: 
*/


model cs_model

global {
	float rifle_damage <- 25.0;
	float rifle_accuracy <- 0.5;
	float rifle_speed_decrease <- 0.5;
	int rifle_cost <- 100;
	int rifle_reward <- 30;
	
	
	float pistol_damage <- 10.0;
	float pistol_accuracy <- 0.9;
	float pistol_speed_decrease <- 0.1;
	int pistol_reward <- 100;
	
}

species gun {
	float damage;
	float accuracy;
	float speed_decrease;
	int cost;
	int reward;
}


species rifle parent: gun {
	float damage <- rifle_damage;
	float accuracy <- rifle_accuracy;
	float speed_decrease <- rifle_speed_decrease;
	int cost <- rifle_cost;
	int reward <- rifle_reward;
}

species pistol parent: gun {
	float damage <- pistol_damage;
	float accuracy <- pistol_accuracy;
	float speed_decrease <- pistol_speed_decrease;
	int cost <- 0;
	int reward <- pistol_reward;
}


