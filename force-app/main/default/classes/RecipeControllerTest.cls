@IsTest
private class RecipeControllerTest {
    @TestSetup
    static void setupData() {
        List<Recipe__c> recipes = new List<Recipe__c>{
            new Recipe__c(Name='RAD Demo Recipe', Description__c='Demo recipe',
                Servings__c=4, Active_Time__c=30, Active_Time_Units__c='Minutes',
                Draft__c=true),
            new Recipe__c(Name='RAD Other Recipe', Description__c='Separate recipe',
                Servings__c=2, Active_Time__c=20, Active_Time_Units__c='Minutes',
                Draft__c=true),
            new Recipe__c(Name='RAD Empty Recipe', Description__c='No ingredients',
                Servings__c=4, Active_Time__c=10, Active_Time_Units__c='Minutes',
                Draft__c=true)
        };
        insert recipes;
        insert new List<Ingredient__c>{
            new Ingredient__c(Name='Flour', Recipe__c=recipes[0].Id,
                Measurement__c=4, Measurement_Type__c='Cups', Notes__c='Sifted'),
            new Ingredient__c(Name='Sugar', Recipe__c=recipes[0].Id,
                Measurement__c=1.5, Measurement_Type__c='Tbl'),
            new Ingredient__c(Name='Rice', Recipe__c=recipes[1].Id,
                Measurement__c=2, Measurement_Type__c='Cups')
        };
    }

    private static Id recipeId(String recipeName) {
        return [SELECT Id FROM Recipe__c WHERE Name = :recipeName LIMIT 1].Id;
    }

    @IsTest
    static void testAddIngredient() {
        Id parentId = recipeId('RAD Demo Recipe');
        Test.startTest();
        RecipeController.addIngredient('Salt', 0.5, 'Tsp', parentId);
        Test.stopTest();
        Ingredient__c saved = [
            SELECT Name, Recipe__c, Measurement__c, Measurement_Type__c
            FROM Ingredient__c WHERE Name = 'Salt' AND Recipe__c = :parentId
        ];
        System.assertEquals('Salt', saved.Name);
        System.assertEquals(parentId, saved.Recipe__c);
        System.assertEquals(0.5, saved.Measurement__c);
        System.assertEquals('Tsp', saved.Measurement_Type__c);
    }

    @IsTest
    static void testGroceryListOnlySelectedRecipe() {
        Id parentId = recipeId('RAD Demo Recipe');
        Test.startTest();
        List<Ingredient__c> result = RecipeController.generateGroceryList(parentId);
        Test.stopTest();
        System.assertEquals(2, result.size());
        System.assertEquals('Flour', result[0].Name);
        System.assertNotEquals(null, result[0].Id);
        System.assertEquals(4, result[0].Measurement__c);
        System.assertEquals('Cups', result[0].Measurement_Type__c);
        System.assertEquals('Sifted', result[0].Notes__c);
        System.assertEquals('Sugar', result[1].Name);
    }

    @IsTest
    static void testScaleDownUpAndNoDatabaseChange() {
        Id parentId = recipeId('RAD Demo Recipe');
        Test.startTest();
        Integer dmlBefore = Limits.getDmlStatements();
        List<Ingredient__c> half = RecipeController.scaleRecipeForServings(parentId, 2);
        List<Ingredient__c> doubleAmount = RecipeController.scaleRecipeForServings(parentId, 8);
        List<Ingredient__c> same = RecipeController.scaleRecipeForServings(parentId, 4);
        System.assertEquals(dmlBefore, Limits.getDmlStatements(), 'Preview must not use DML.');
        Test.stopTest();

        System.assertEquals(2, half.size());
        System.assertEquals(2, half[0].Measurement__c);
        System.assertEquals(0.75, half[1].Measurement__c);
        System.assertEquals(8, doubleAmount[0].Measurement__c);
        System.assertEquals(3, doubleAmount[1].Measurement__c);
        System.assertEquals(4, same[0].Measurement__c);
        System.assertEquals('Cups', half[0].Measurement_Type__c);
        System.assertEquals('Sifted', half[0].Notes__c);
        System.assertEquals(half[0].Id, doubleAmount[0].Id);
        List<Ingredient__c> stored = RecipeController.generateGroceryList(parentId);
        System.assertEquals(4, stored[0].Measurement__c);
        System.assertEquals(1.5, stored[1].Measurement__c);
        System.assertEquals(4, [SELECT Servings__c FROM Recipe__c WHERE Id = :parentId].Servings__c);
    }

    @IsTest
    static void testEmptyRecipeAndNullGroceryId() {
        Id parentId = recipeId('RAD Empty Recipe');
        Test.startTest();
        System.assertEquals(0, RecipeController.generateGroceryList(parentId).size());
        System.assertEquals(0, RecipeController.scaleRecipeForServings(parentId, 8).size());
        System.assertEquals(0, RecipeController.generateGroceryList(null).size());
        Test.stopTest();
    }

    @IsTest
    static void testInvalidInputs() {
        Id parentId = recipeId('RAD Demo Recipe');
        Test.startTest();
        Boolean scaleRejected = false;
        try {
            RecipeController.scaleRecipeForServings(parentId, 0);
        } catch (AuraHandledException expected) {
            scaleRejected = true;
        }
        Boolean addRejected = false;
        try {
            RecipeController.addIngredient('', 1, 'Cups', parentId);
        } catch (AuraHandledException expected) {
            addRejected = true;
        }
        Test.stopTest();
        System.assert(scaleRejected, 'Zero servings must be rejected.');
        System.assert(addRejected, 'Blank ingredient names must be rejected.');
        System.assertEquals(2, RecipeController.generateGroceryList(parentId).size());
    }

    @IsTest
    static void testExistingRecipeSearch() {
        Test.startTest();
        List<Recipe__c> allRecipes = RecipeController.getAllRecipes();
        List<Recipe__c> blankSearch = RecipeController.searchRecipes('  ');
        List<Recipe__c> matched = RecipeController.searchRecipes('Demo');
        Test.stopTest();
        System.assertEquals(3, allRecipes.size());
        System.assertEquals(3, blankSearch.size());
        System.assertEquals(1, matched.size());
        System.assertEquals('RAD Demo Recipe', matched[0].Name);
    }
}
